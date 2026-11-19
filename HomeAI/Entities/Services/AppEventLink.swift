import Adapty
import Foundation
import Sentry

/// Deep links of App Store In-App Events: `rehomely://event/<event_id>?source=app_store_event`.
///
/// Opening one only records where the user came from; navigation stays the normal launch (splash, onboarding or Home).
/// The event id is kept for 24 h so the paywall funnel and generations can be attributed to the event.
enum AppEventLink {
    static let scheme = "rehomely"
    private static let attributionWindow: TimeInterval = 24 * 60 * 60
    private static let eventIDKey = "app_event_link.event_id"
    private static let openedAtKey = "app_event_link.opened_at"

    struct Parsed: Equatable {
        let eventID: String
        let source: String
        let path: String
    }

    /// The event id of an event link opened during the last 24 h.
    static var activeEventID: String? {
        let defaults = UserDefaults.standard
        guard let id = defaults.string(forKey: eventIDKey) else { return nil }
        let openedAt = defaults.double(forKey: openedAtKey)
        guard openedAt > 0, Date().timeIntervalSince1970 - openedAt < attributionWindow else { return nil }
        return id
    }

    /// Adds `app_event_id` while an event link is active.
    static func attributed(_ properties: [String: Any]) -> [String: Any] {
        guard let id = activeEventID, properties["app_event_id"] == nil else { return properties }
        var result = properties
        result["app_event_id"] = id
        return result
    }

    /// Returns false for URLs that are not ours, so other handlers still get them.
    @discardableResult
    static func handle(_ url: URL, coldStart: Bool) -> Bool {
        guard let link = parse(url) else { return false }
        let defaults = UserDefaults.standard
        let didShowOnboarding: Bool? = UserDefaultsManager.shared.getValue(forKey: Constants.Keys.didShowOnboarding)
        let isFirstLaunch = didShowOnboarding != true
        defaults.set(link.eventID, forKey: eventIDKey)
        defaults.set(Date().timeIntervalSince1970, forKey: openedAtKey)

        let properties: [String: Any] = [
            "source": link.source,
            "event_id": link.eventID,
            "path": link.path,
            "launch": coldStart ? "cold" : "warm",
            "is_first_launch": isFirstLaunch,
        ]
        AmplitudeService.shared.logRedesignEvent("deeplink_open", properties: properties)
        #if DEBUG
        NSLog("[AppEventLink] deeplink_open %@", String(describing: properties))
        #endif

        let crumb = Breadcrumb(level: .info, category: "deeplink")
        crumb.message = "app_event \(link.eventID)"
        crumb.data = properties
        SentrySDK.addBreadcrumb(crumb)

        Task { await saveToAdapty(eventID: link.eventID) }
        return true
    }

    /// `rehomely://event/<id>` (also `rehomely://event?id=<id>`). Anything else is ignored.
    static func parse(_ url: URL) -> Parsed? {
        guard url.scheme?.lowercased() == scheme, url.host?.lowercased() == "event" else { return nil }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func query(_ name: String) -> String? { items.first { $0.name == name }?.value }
        let rawID = url.pathComponents.first { $0 != "/" } ?? query("id") ?? ""
        guard let eventID = sanitized(rawID) else { return nil }
        return Parsed(eventID: eventID,
                      source: sanitized(query("source") ?? "") ?? "app_store_event",
                      path: "event/\(eventID)")
    }

    /// Lower-case `[a-z0-9_-]`, at most 40 characters (also fits Adapty custom attribute limits).
    private static func sanitized(_ value: String) -> String? {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789_-")
        let cleaned = String(value.lowercased().filter { allowed.contains($0) }.prefix(40))
        return cleaned.isEmpty ? nil : cleaned
    }

    @MainActor
    private static func saveToAdapty(eventID: String) async {
        await AdaptyService.shared.awaitUserReady()
        do {
            let params = try AdaptyProfileParameters.Builder()
                .with(customAttribute: eventID, forKey: "last_app_event")
                .build()
            try await Adapty.updateProfile(params: params)
        } catch {
            ErrorReporter.report(error, operation: "adapty_app_event", details: .init(provider: "adapty"))
        }
    }
}
