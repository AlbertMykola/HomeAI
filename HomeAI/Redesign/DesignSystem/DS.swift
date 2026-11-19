import UIKit

/// Redesign (variant A) tokens. Colors live in Assets.xcassets/RedesignColors so XIBs and code share them.
enum DS {

    enum Color {
        static let lime = UIColor(named: "dsLime")!
        static let limeTop = UIColor(named: "dsLimeTop")!
        static let limeBottom = UIColor(named: "dsLimeBottom")!
        static let limeSoft = UIColor(named: "dsLimeSoft")!
        static let limeText = UIColor(named: "dsLimeText")!
        static let link = UIColor(named: "dsLink")!
        static let surface = UIColor(named: "dsSurface")!
        /// Screen background: white / #0E0E0F.
        static let background = UIColor(named: "dsBackground")!
        /// Raised surface on grey groups (icon boxes, knobs): white / #2C2C2E.
        static let card = UIColor(named: "dsCard")!
        static let textPrimary = UIColor(named: "dsTextPrimary")!
        static let textSecondary = UIColor(named: "dsTextSecondary")!
        static let textTertiary = UIColor(named: "dsTextTertiary")!
        static let limeTint = UIColor(named: "dsLimeTint")!
    }

    enum Font {
        static func geologica(_ weight: GeologicaWeight, _ size: CGFloat) -> UIFont {
            UIFont.geologica(.standard(weight), size: size)
        }
    }

    // MARK: - Motion

    enum Motion {
        /// cubic-bezier(0.45, 1.45, 0.8, 1) — "pop" used across Figma timelines.
        static let easeOutBack = UICubicTimingParameters(controlPoint1: CGPoint(x: 0.45, y: 1.45),
                                                         controlPoint2: CGPoint(x: 0.8, y: 1))
        /// Figma "gentle" spring (≈ damping 0.78, response 0.5).
        static func gentleSpring(duration: TimeInterval = 0.55) -> UIViewPropertyAnimator {
            UIViewPropertyAnimator(duration: duration, dampingRatio: 0.78)
        }

        static var reduceMotion: Bool {
            #if DEBUG
            if AppQA.enabled, let value = AppQA.reduceMotion { return value }
            #endif
            return UIAccessibility.isReduceMotionEnabled
        }

        /// Runs `animations` after `delay` using a property animator (ease-out by default).
        @discardableResult
        static func animate(_ duration: TimeInterval,
                            delay: TimeInterval = 0,
                            timing: UITimingCurveProvider = UICubicTimingParameters(animationCurve: .easeOut),
                            _ animations: @escaping () -> Void,
                            completion: (() -> Void)? = nil) -> UIViewPropertyAnimator {
            #if DEBUG
            if AppQA.enabled && AppQA.snapshot {
                UIView.performWithoutAnimation(animations)
                completion?()
                return UIViewPropertyAnimator(duration: 0, curve: .linear)
            }
            #endif
            let animator = UIViewPropertyAnimator(duration: duration, timingParameters: timing)
            animator.addAnimations(animations)
            animator.addCompletion { _ in completion?() }
            animator.startAnimation(afterDelay: delay)
            return animator
        }

        /// Figma "bouncy" entrance: opacity ease-out + transform spring (ζ≈0.75, 450 ms, ~3 % overshoot).
        static func enterBouncy(_ view: UIView?, delay: TimeInterval, dy: CGFloat = 12, scale: CGFloat = 1,
                                duration: TimeInterval = 0.45) {
            guard let view else { return }
            #if DEBUG
            if AppQA.enabled && AppQA.snapshot { view.alpha = 1; view.transform = .identity; return }
            #endif
            guard !reduceMotion else { enter(view, delay: delay); return }
            view.alpha = 0
            view.transform = CGAffineTransform(translationX: 0, y: dy).scaledBy(x: scale, y: scale)
            animate(duration, delay: delay) { view.alpha = 1 }
            let spring = UIViewPropertyAnimator(duration: duration, dampingRatio: 0.75) { view.transform = .identity }
            spring.startAnimation(afterDelay: delay)
        }

        /// Shows views that start hidden (alpha 0) together with the push / presentation bringing their screen in.
        /// Entrance animations started from viewWillAppear only begin once a push has ended (iOS 26+), so pushed
        /// screens slid in empty and filled up 0.5–1 s later. Returns false when there's no animated transition
        /// (the caller then runs its usual entrance).
        @discardableResult
        static func revealWithTransition(of controller: UIViewController, _ views: [UIView?],
                                         completion: (() -> Void)? = nil) -> Bool {
            guard let coordinator = controller.transitionCoordinator, coordinator.isAnimated else { return false }
            coordinator.animate(alongsideTransition: { _ in
                views.forEach { $0?.alpha = 1; $0?.transform = .identity }
            }, completion: { _ in
                views.forEach { $0?.alpha = 1; $0?.transform = .identity }
                completion?()
            })
            return true
        }

        /// Entrance used by most screens: fade + offset (+ optional scale) → identity.
        static func enter(_ view: UIView?, delay: TimeInterval, dy: CGFloat = 0, dx: CGFloat = 0,
                          scale: CGFloat = 1, duration: TimeInterval = 0.45, pop: Bool = false, spring: Bool = false) {
            guard let view else { return }
            #if DEBUG
            if AppQA.enabled && AppQA.snapshot { view.alpha = 1; view.transform = .identity; return }
            #endif
            if reduceMotion {
                view.transform = .identity
                view.alpha = 0
                animate(0.2, delay: min(delay, 0.1)) { view.alpha = 1 }
                return
            }
            view.alpha = 0
            view.transform = CGAffineTransform(translationX: dx, y: dy).scaledBy(x: scale, y: scale)
            if spring {
                let animator = gentleSpring(duration: duration + 0.15)
                animator.addAnimations { view.alpha = 1; view.transform = .identity }
                animator.startAnimation(afterDelay: delay)
            } else {
                animate(duration, delay: delay, timing: pop ? easeOutBack : UICubicTimingParameters(animationCurve: .easeOut)) {
                    view.alpha = 1
                    view.transform = .identity
                }
            }
        }
    }

    // MARK: - Haptics

    enum Haptic {
        static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        static func selection() { UISelectionFeedbackGenerator().selectionChanged() }
        static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
        static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    }
}

extension UIColor {
    /// "EFE8DD" or "#EFE8DD".
    convenience init(hex: String) {
        let value = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(red: CGFloat((value >> 16) & 0xFF) / 255, green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }
}

/// Before/after slider loop shared by onboarding O1 and the Home hero: the divider runs to the left edge so the
/// whole result shows, holds, eases back to the middle, holds, and returns to the edge. Fractions are the visible
/// share of the "before" image (0 = all "after").
enum BeforeAfterLoop {
    static let middle: CGFloat = 0.5
    static let travel: TimeInterval = 0.9
    static let edgeHold: TimeInterval = 0.7
    static let middleHold: TimeInterval = 0.4
    static var period: TimeInterval { edgeHold + travel + middleHold + travel }

    /// Cosine ease-in-out on 0…1.
    static func ease(_ value: Double) -> CGFloat {
        CGFloat((1 - cos(min(1, max(0, value)) * .pi)) / 2)
    }

    /// Fraction `t` seconds into the loop, which starts as the divider reaches the edge.
    static func fraction(at t: TimeInterval) -> CGFloat {
        let t = t.truncatingRemainder(dividingBy: period)
        if t < edgeHold { return 0 }
        if t < edgeHold + travel { return middle * ease((t - edgeHold) / travel) }
        if t < edgeHold + travel + middleHold { return middle }
        return middle * (1 - ease((t - edgeHold - travel - middleHold) / travel))
    }

    /// Line and handle fade over the last `fadeWidth` points instead of sitting half-clipped at the edge.
    static func edgeAlpha(dividerX: CGFloat, fadeWidth: CGFloat) -> CGFloat {
        min(1, max(0, dividerX / max(fadeWidth, 1)))
    }
}
