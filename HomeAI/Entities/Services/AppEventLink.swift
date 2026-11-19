import Adapty
import Foundation
import Sentry

/// One deep link for every App Store In-App Event: `rehomely://app-event` (the same URL in each event in ASC).
///
/// An id is optional and only kept for compatibility: `rehomely://app-event?id=<id>`, `rehomely://event/<id>`.
/// Opening the link only records where the user came from; navigation stays the normal launch (splash, onboarding
/// or Home). For 24 h after the open the paywall funnel and generations carry `from_app_event = true`.
enum AppEventLink {
    static let scheme = "rehomely"
    private static let hosts: Set<String> = ["app-event", "event"]
    private static let attributionWindow: TimeInterval = 24 * 60 * 60
    private static let eventIDKey = "app_event_link.event_id"
    private static let openedAtKey = "app_event_link.opened_at"

    struct Parsed: Equatable {
        let eventID: String?
        let source: String
        let path: String
    }

    /// True for 24 h after an event link was opened.
    static var isActive: Bool {
        let openedAt = UserDefaults.standard.double(forKey: openedAtKey)
        return openedAt > 0 && Date().timeIntervalSince1970 - openedAt < attributionWindow
    }

    /// Adds `from_app_event = true` (and `app_event_id` when the link had one) while an event link is active.
    static func attributed(_ properties: [String: Any]) -> [String: Any] {
        guard isActive else { return properties }
        var result = properties
        result["from_app_event"] = true
        if let id = UserDefaults.standard.string(forKey: eventIDKey), result["app_event_id"] == nil {
            result["app_event_id"] = id
        }
        return result
    }

    /// Returns false for URLs that are not ours, so other handlers still get them.
    @discardableResult
    static func handle(_ url: URL, coldStart: Bool) -> Bool {
        guard let link = parse(url) else { return false }
        let defaults = UserDefaults.standard
        let didShowOnboarding: Bool? = UserDefaultsManager.shared.getValue(forKey: Constants.Keys.didShowOnboarding)
        defaults.set(Date().timeIntervalSince1970, forKey: openedAtKey)
        if let id = link.eventID {
            defaults.set(id, forKey: eventIDKey)
        } else {
            defaults.removeObject(forKey: eventIDKey)
        }

        var properties: [String: Any] = [
            "source": link.source,
            "path": link.path,
            "launch": coldStart ? "cold" : "warm",
            "is_first_launch": didShowOnboarding != true,
        ]
        if let id = link.eventID { properties["event_id"] = id }
        AmplitudeService.shared.logRedesignEvent("deeplink_open", properties: properties)
        #if DEBUG
        NSLog("[AppEventLink] deeplink_open %@", String(describing: properties))
        #endif

        let crumb = Breadcrumb(level: .info, category: "deeplink")
        crumb.message = "app_event"
        crumb.data = properties
        SentrySDK.addBreadcrumb(crumb)

        Task { await saveToAdapty(eventID: link.eventID) }
        return true
    }

    static func parse(_ url: URL) -> Parsed? {
        guard url.scheme?.lowercased() == scheme, let host = url.host?.lowercased(), hosts.contains(host) else {
            return nil
        }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func query(_ name: String) -> String? { items.first { $0.name == name }?.value }
        let eventID = sanitized(query("id") ?? url.pathComponents.first { $0 != "/" } ?? "")
        return Parsed(eventID: eventID,
                      source: sanitized(query("source") ?? "") ?? "app_store_event",
                      path: eventID.map { "\(host)/\($0)" } ?? host)
    }

    /// Lower-case `[a-z0-9_-]`, at most 40 characters (also fits Adapty custom attribute limits).
    private static func sanitized(_ value: String) -> String? {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789_-")
        let cleaned = String(value.lowercased().filter { allowed.contains($0) }.prefix(40))
        return cleaned.isEmpty ? nil : cleaned
    }

    @MainActor
    private static func saveToAdapty(eventID: String?) async {
        await AdaptyService.shared.awaitUserReady()
        do {
            var builder = try AdaptyProfileParameters.Builder()
                .with(customAttribute: "true", forKey: "from_app_event")
            if let eventID {
                builder = try builder.with(customAttribute: eventID, forKey: "last_app_event")
            }
            try await Adapty.updateProfile(params: builder.build())
        } catch {
            ErrorReporter.report(error, operation: "adapty_app_event", details: .init(provider: "adapty"))
        }
    }
}
