import UIKit

final class OnboardingPageViewController: UIViewController, OBPageChild {
    enum Page: Int {
        // Order = position in the pager (the stepper shows rawValue): O1 room, O2 own words, O3 tools.
        case room, words, tools
        var title: String { "onboarding_\(self)_title".localized }
        var subtitle: String { "onboarding_\(self)_subtitle".localized }
    }

    @IBOutlet private(set) weak var heroView: OnboardingHeroView!
    @IBOutlet private weak var panelView: UIView!
    @IBOutlet private(set) weak var titleLabel: UILabel!
    @IBOutlet private(set) weak var subtitleLabel: UILabel!
    @IBOutlet private weak var stepper: OnboardingStepper!
    @IBOutlet private(set) weak var nextButton: DSPrimaryButton!
    @IBOutlet private weak var nextLabel: UILabel!
    @IBOutlet private weak var panelHeight: NSLayoutConstraint!
    @IBOutlet private weak var titleHeight: NSLayoutConstraint!
    @IBOutlet private weak var subtitleHeight: NSLayoutConstraint!
    @IBOutlet private weak var stepHeight: NSLayoutConstraint!
    @IBOutlet private weak var buttonGap: NSLayoutConstraint!
    @IBOutlet private weak var panelTopPadding: NSLayoutConstraint!
    @IBOutlet private weak var titleTop: NSLayoutConstraint!
    @IBOutlet private weak var subtitleTop: NSLayoutConstraint!
    @IBOutlet private weak var buttonBottom: NSLayoutConstraint!
    @IBOutlet private weak var buttonHeight: NSLayoutConstraint!
    @IBOutlet private var horizontalInsets: [NSLayoutConstraint]!
    @IBOutlet private weak var horizontalViewportView: OnboardingViewportView!
    @IBOutlet private var viewportSafeConstraints: [NSLayoutConstraint]!
    /// iPhone Duo unfolded, landscape (Figma Duo/L/01): the visual fills the left pane, dots, text and Continue
    /// sit centred in the right column. Sets in Onboarding.storyboard (phone 999 / split 1); iPhones unchanged.
    @IBOutlet private var phoneConstraints: [NSLayoutConstraint]!
    @IBOutlet private var splitConstraints: [NSLayoutConstraint]!
    private lazy var layoutSwitch = DSLayoutSwitch(phone: phoneConstraints, unfolded: splitConstraints)
    /// Closed iPhone Duo (Figma Duo/C/01): the panel runs under the status rail on the right edge too.
    @IBOutlet private weak var panelViewportTrailing: NSLayoutConstraint!
    @IBOutlet private weak var panelEdgeTrailing: NSLayoutConstraint!
    private var isClosedDuo: Bool { UIDevice.isFoldablePhone && !DSWideLayout.isWide(view.bounds.width) }
    private var isSplit: Bool {
        UIDevice.isFoldablePhone && view.bounds.width > view.bounds.height && DSWideLayout.isWide(view.bounds.width)
    }
    /// iPhone Duo unfolded, portrait (Figma Duo/P/01): the visual ends at 600 pt, the text and Continue use the
    /// full width with the iPhone side inset.
    private var isUnfoldedPortrait: Bool {
        UIDevice.isFoldablePhone && view.bounds.width <= view.bounds.height && DSWideLayout.isWide(view.bounds.width)
    }
    @objc private var horizontalViewportGuide: UILayoutGuide? {
        usesParentHorizontalViewport ? horizontalViewportView?.layoutMarginsGuide : nil
    }

    private(set) var page: Page = .room
    weak var obDelegate: OBPageChildDelegate?
    private var usesParentHorizontalViewport = false
    private var layoutSize: CGSize { usesParentHorizontalViewport ? view.bounds.size : view.dsLayoutSize }

    func obUseParentHorizontalViewport() {
        guard !usesParentHorizontalViewport else { return }
        usesParentHorizontalViewport = true
        if isViewLoaded {
            applyParentViewport()
            view.setNeedsLayout()
        }
    }

    private func applyParentViewport() {
        viewportSafeConstraints.forEach { $0.priority = .init(250) }
    }

    static func make(page: Page) -> OnboardingPageViewController {
        let identifier = page == .tools ? "OnboardingTools" : page == .words ? "OnboardingWords" : "OnboardingPageViewController"
        let controller = AppStoryboard.instantiate(OnboardingPageViewController.self, identifier: identifier)
        controller.page = page
        return controller
    }

    required init?(coder: NSCoder) { super.init(coder: coder) }

    override var preferredStatusBarStyle: UIStatusBarStyle { page == .tools ? .darkContent : .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        if usesParentHorizontalViewport { applyParentViewport() }
        view.clipsToBounds = true
        titleLabel.text = page.title
        subtitleLabel.text = page.subtitle
        nextLabel.text = "ob_continue".localized
        nextLabel.textColor = .black
        nextButton.accessibilityLabel = nextLabel.text
        nextButton.accessibilityIdentifier = "onboarding.continue"
        stepper.currentPage = page.rawValue
        heroView.configure(page: page)
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let split = isSplit
        _ = layoutSwitch.set(unfolded: split)
        // Closed Duo (Figma Duo/C/01): the visual runs under the status rail on the right edge (the text and
        // Continue stay beside it). The split constraint pins the hero to the centre; offset it to the edge.
        let closedDuo = isClosedDuo
        panelViewportTrailing.priority = closedDuo ? .init(1) : .init(999)
        panelEdgeTrailing.priority = closedDuo ? .init(999) : .init(1)
        if !split, let heroPhone = phoneConstraints.first(where: { $0.firstItem === heroView || $0.secondItem === heroView }),
           let heroEdge = splitConstraints.first(where: { $0.firstItem === heroView || $0.secondItem === heroView }) {
            heroPhone.priority = closedDuo ? .init(1) : .init(999)
            heroEdge.priority = closedDuo ? .init(999) : .init(1)
            if closedDuo { heroEdge.constant = view.bounds.width / 2 }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let layout = OnboardingLayout(size: layoutSize)
        let s = layout.scale
        let split = isSplit
        // Split: the right column (window half minus the system rail) gets the iPhone side inset.
        let columnWidth = split ? view.bounds.width / 2 - view.safeAreaInsets.right : layoutSize.width
        let unfoldedPortrait = isUnfoldedPortrait
        let inset = split || unfoldedPortrait ? layout.value(24) : layout.inset(in: layoutSize.width)
        // Closed Duo: the panel reaches the screen edge, its content keeps clear of the status rail.
        // In the pager the scroll view already ends at the rail; a page parked off screen to the right still
        // reports the rail as its own inset, which squeezed pages 2+ narrower than page 1.
        let rail = isClosedDuo && !usesParentHorizontalViewport ? view.safeAreaInsets.right : 0
        horizontalInsets.forEach { $0.constant = inset + ($0.firstItem === panelView ? rail : 0) }
        // Reset to the design constants before scaling: repeated layout must be idempotent.
        let scaledConstraints: [(NSLayoutConstraint, CGFloat)] = [
            (panelTopPadding, 28), (titleTop, 14), (subtitleTop, 14), (buttonBottom, 10), (buttonHeight, 56),
            (stepHeight, 6), (buttonGap, 16)
        ]
        for (constraint, base) in scaledConstraints {
            constraint.constant = base
            constraint.scaleConstant(height: layout.referenceHeight)
        }
        buttonBottom.constant = max(layout.value(10), layout.value(44) - view.safeAreaInsets.bottom)
        titleLabel.font = layout.font(.semiBold, 30)
        subtitleLabel.font = layout.font(.regular, 15)
        style(titleLabel, lineHeight: layout.value(33.6), kern: -0.3 * s)
        style(subtitleLabel, lineHeight: layout.value(21))
        nextLabel.font = layout.font(.semiBold, 17)
        panelView.layer.cornerRadius = layout.value(34)
        panelView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        stepper.scale = s
        // Auto Layout rounds the two edges to device pixels. Measure conservatively
        // so a word at the wrap boundary cannot lose a line after that rounding.
        let width = floor(columnWidth - inset * 2)
        let titleSize = titleLabel.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        let subtitleSize = subtitleLabel.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        // UILabel's intrinsic height can lag behind an attributed font/width change during resize.
        titleHeight.constant = ceil(titleSize.height)
        subtitleHeight.constant = ceil(subtitleSize.height)
        let contentHeight = layout.value(28 + 6 + 14 + 14 + 16 + 56) + titleHeight.constant + subtitleHeight.constant + buttonBottom.constant + view.safeAreaInsets.bottom
        panelHeight.constant = max(layout.value(300) + max(0, view.safeAreaInsets.bottom - layout.value(34)), contentHeight)
        if unfoldedPortrait {
            // Flat panel from 600 pt; dots and text centred between its top and Continue.
            panelHeight.constant = max(contentHeight, view.bounds.height - layout.value(600))
            panelView.layer.cornerRadius = 0
            let text = stepHeight.constant + titleTop.constant + titleHeight.constant + subtitleTop.constant + subtitleHeight.constant
            let buttonTop = panelHeight.constant - view.safeAreaInsets.bottom - buttonBottom.constant - buttonHeight.constant
            panelTopPadding.constant = max(layout.value(28), (buttonTop - buttonGap.constant - text) / 2)
        }
        if split {
            // Full-height right column: dots, text and Continue as one block in its middle; the visual fills the
            // left pane. The panes meet at the hinge (window centre), not at this page's centre (the rail is beside it).
            let block = stepHeight.constant + titleTop.constant + titleHeight.constant + subtitleTop.constant
                + subtitleHeight.constant + buttonGap.constant + buttonHeight.constant
            let top = max(layout.value(28), (view.bounds.height - block) / 2)
            panelTopPadding.constant = top
            buttonBottom.constant = max(layout.value(10), view.bounds.height - view.safeAreaInsets.bottom - top - block)
            panelHeight.constant = view.bounds.height
            panelView.layer.cornerRadius = 0
            // Pages start at the window's left edge when shown (they can be laid out off screen while paging).
            if let window = view.window {
                let hinge = window.bounds.midX - view.bounds.midX
                splitConstraints.forEach { if abs($0.constant - hinge) > 0.5 { $0.constant = hinge } }
            }
        }
        heroView.panelTop = split ? view.bounds.height - layout.value(48) : view.bounds.height - panelHeight.constant
        heroView.layoutScale = s
        heroView.fullWidthPrompt = unfoldedPortrait || split
        heroView.trailingInset = rail
    }

    private func style(_ label: UILabel, lineHeight: CGFloat, kern: CGFloat = 0) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.minimumLineHeight = lineHeight
        paragraph.maximumLineHeight = lineHeight
        label.attributedText = NSAttributedString(string: label.text ?? "", attributes: [
            .font: label.font as Any, .foregroundColor: label.textColor as Any,
            .paragraphStyle: paragraph, .kern: kern
        ])
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        obPauseHeroAnimation()
    }

    func obPrepareHeroForAppearance() { heroView?.prepare() }
    func obPauseHeroAnimation() { heroView?.pause() }
    func obStartHeroAnimation() { heroView?.start() }

    @IBAction private func nextAction(_ sender: UIControl) {
        DS.Haptic.light()
        obDelegate?.obChildRequestsNext(self)
    }

}
