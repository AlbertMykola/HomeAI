import UIKit

/// A/04 · W3 Pick a style. Layout: Wizard.storyboard.
final class WizardStyleViewController: WizardStepViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var chipScrollView: UIScrollView!
    @IBOutlet private var filterChips: [DSChipControl]!
    @IBOutlet private weak var collectionView: UICollectionView!

    override var step: WizardSession.Step { .style }

    private enum Filter: Int, CaseIterable { case all, popular, cozy, minimal, seasonal }

    private struct Item: Equatable {
        let style: WizardSession.Style?   // nil = Custom tile
        let title: String
        let imagePath: String?
        let badge: String?
    }

    private var filter: Filter = .all
    private var items: [Item] = []
    private var didAnimate = false

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.text = "Pick a style".localized
        subtitleLabel.text = "Swipe for more. You can mix styles later.".localized
        let chipTitles = ["All", "Popular", "Cozy", "Minimal", "Seasonal"]
        sortedChips.enumerated().forEach { index, chip in
            chip.subviews.first?.subviews.compactMap { $0 as? UILabel }.first?.text = chipTitles[index].localized
            chip.accessibilityLabel = chipTitles[index].localized
        }
        configureSeasonalChip()

        collectionView.dataSource = self
        collectionView.delegate = self
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handlePeek(_:)))
        collectionView.addGestureRecognizer(longPress)
        reloadItems()
        collectionView.alpha = 0
        chipScrollView.alpha = 0
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let iconSide = OnboardingLayout(size: view.dsLayoutSize).value(18)
        seasonalIconSize.forEach { if abs($0.constant - iconSide) > 0.5 { $0.constant = iconSide } }
        if let layout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            let metrics = OnboardingLayout(size: view.dsLayoutSize)
            // 3 columns at iPhone width; wider windows (Duo portrait 629 pt, Figma Duo/P/04 W3) fit 5 at the same size.
            let columns: CGFloat = collectionView.bounds.width >= 560 ? 5 : 3
            let width = floor((collectionView.bounds.width - metrics.value(40) - metrics.value(13) * (columns - 1)) / columns)
            layout.minimumLineSpacing = metrics.value(16)
            // Title row below the tile: 6 pt gap + one line of the title at its scaled size (semibold when chosen).
            // On the closed Duo the font scales up more than the fixed 23 pt allowance, which clipped the label.
            let titleFont = DS.Font.geologica(.semiBold, CGFloat(13).scaledByHeight(height: 852 * metrics.scale))
            let tileHeight = max(width * 136 / 109, metrics.value(136))
            let height = max(width * 136 / 109 + metrics.value(23), tileHeight + metrics.value(6) + titleFont.lineHeight)
            let size = CGSize(width: width, height: height)
            if layout.itemSize != size { layout.itemSize = size }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didAnimate else { return }
        didAnimate = true
        chipScrollView.alpha = 1
        collectionView.alpha = 1
        enter(sortedChips, from: 0.05, step: 0.05, dy: 0, dx: 24)
        let cells = collectionView.visibleCells.sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }
        enter(cells, from: 0.15, step: 0.04, dy: 0, scale: 0.92, spring: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            (self?.collectionView.cellForItem(at: IndexPath(item: 0, section: 0)) as? WizardStyleCell)?.spinCustomIcon()
        }
    }

    private var sortedChips: [DSChipControl] { filterChips.sorted { $0.tag < $1.tag } }
    private var seasonalIconSize: [NSLayoutConstraint] = []

    /// Figma A/04 W3: "Seasonal" is the 2nd chip and carries a clay tree icon (18 pt, 4 pt before the label).
    private func configureSeasonalChip() {
        guard let chip = filterChips.first(where: { $0.tag == Filter.seasonal.rawValue }) else { return }
        if let row = chip.superview as? UIStackView, let index = row.arrangedSubviews.firstIndex(of: chip), index != 1 {
            row.removeArrangedSubview(chip)
            row.insertArrangedSubview(chip, at: 1)
        }
        guard let content = chip.subviews.first as? UIStackView,
              let tree = UIImage(named: "xmas_style_chip_tree") else { return }
        let icon = UIImageView(image: tree)
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        seasonalIconSize = [icon.widthAnchor.constraint(equalToConstant: 18), icon.heightAnchor.constraint(equalToConstant: 18)]
        NSLayoutConstraint.activate(seasonalIconSize)
        content.insertArrangedSubview(icon, at: 0)
        content.setCustomSpacing(4, after: icon)
    }

    // MARK: Data

    private func reloadItems() {
        var list: [Item] = [Item(style: nil, title: "Your own".localized, imagePath: nil, badge: nil)]
        let popular = "Popular".localized
        switch session.option {
        case .exterior:
            list += StyleExteriorType.allCases.filter { $0 != .noStyle && $0 != .custom && matches(exterior: $0) }
                .map { Item(style: .exterior($0), title: $0.name, imagePath: $0.image,
                           badge: [.modern, .contemporary].contains($0) ? popular : nil) }
        case .garden:
            list += GardenType.allCases.filter { $0 != .noStyle && $0 != .custom && matches(garden: $0) }
                .map { Item(style: .garden($0), title: $0.name, imagePath: $0.icon,
                           badge: [.cozy, .frontGarden].contains($0) ? popular : nil) }
        default:
            list += Self.interiorOrder.filter(matches(interior:))
                .map { Item(style: .interior($0), title: $0.name, imagePath: $0.wizardImage, badge: Self.badge(for: $0)) }
        }
        items = list
        collectionView.reloadData()
    }

    private static let popularInterior: [StyleInteriorType] = [.modern, .japandi, .scandinavian, .minimalist]
    /// Figma A/04 W3 order; app styles not in the design follow.
    private static var interiorOrder: [StyleInteriorType] {
        let first: [StyleInteriorType] = [.newYear, .modern, .japandi, .scandinavian, .contemporary, .industrial, .bohemian,
                                          .wabiSabi, .mediterranean, .farmhouse, .artDeco, .loft]
        let rest = StyleInteriorType.allCases.filter { !first.contains($0) && $0 != .noStyle && $0 != .custom }
        return first + rest
    }

    /// Figma: "Seasonal" on New Year, "Popular" on Modern only.
    private static func badge(for style: StyleInteriorType) -> String? {
        switch style {
        case .newYear: return "Seasonal".localized
        case .modern: return "Popular".localized
        default: return nil
        }
    }

    private func matches(interior s: StyleInteriorType) -> Bool {
        switch filter {
        case .all: return true
        case .popular: return Self.popularInterior.contains(s) || [.contemporary, .industrial].contains(s)
        case .cozy: return [.newYear, .bohemian, .farmhouse, .rustic, .wood, .vintage, .wabiSabi, .chocolate, .mediterranean].contains(s)
        case .minimal: return [.minimalist, .japandi, .japanese, .scandinavian, .contemporary, .wabiSabi, .modern].contains(s)
        case .seasonal: return [.newYear, .halloween, .creepy, .tropical, .pink, .cartoon].contains(s)
        }
    }

    private func matches(exterior s: StyleExteriorType) -> Bool {
        switch filter {
        case .all, .seasonal: return filter == .all
        case .popular: return [.modern, .contemporary, .minimalist, .scandinavian, .mediterranean].contains(s)
        case .cozy: return [.cottageStyle, .rustic, .craftsman, .tudor].contains(s)
        case .minimal: return [.minimalist, .modern, .hightech, .scandinavian].contains(s)
        }
    }

    private func matches(garden g: GardenType) -> Bool {
        switch filter {
        case .all: return true
        case .popular: return [.cozy, .frontGarden, .english, .mediterranean, .japaneese].contains(g)
        case .cozy: return [.cozy, .bohemian, .english, .retro].contains(g)
        case .minimal: return [.minimalist, .japaneese, .rockery].contains(g)
        case .seasonal: return [.christmas, .tropical].contains(g)
        }
    }

    // MARK: Actions

    @IBAction private func didTapFilter(_ sender: UIControl) {
        guard let f = Filter(rawValue: sender.tag), f != filter else { return }
        filter = f
        DS.Haptic.selection()
        sortedChips.forEach { $0.setChipSelected($0.tag == f.rawValue, animated: true) }
        UIView.transition(with: collectionView, duration: 0.2, options: .transitionCrossDissolve) {
            self.reloadItems()
        }
    }

    private func select(_ item: Item, at indexPath: IndexPath) {
        guard let style = item.style else {
            CustomStyleSheetViewController.present(from: self, initialText: {
                if case .custom(let text) = session.style { return text }
                return nil
            }()) { [weak self] text in
                self?.session.style = .custom(text)
                self?.refreshStyleCard()
                self?.collectionView.reloadData()
                self?.goToNextStep()
            }
            return
        }
        session.style = style
        refreshStyleCard()
        DS.Haptic.selection()
        collectionView.visibleCells.compactMap { $0 as? WizardStyleCell }.forEach { $0.setChosen(false, animated: true) }
        (collectionView.cellForItem(at: indexPath) as? WizardStyleCell)?.setChosen(true, animated: true)
        view.isUserInteractionEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.view.isUserInteractionEnabled = true
            self?.goToNextStep()
        }
    }

    /// Long press → full-screen peek of the style preview.
    @objc private func handlePeek(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let indexPath = collectionView.indexPathForItem(at: gesture.location(in: collectionView)),
              let cell = collectionView.cellForItem(at: indexPath) as? WizardStyleCell,
              let image = cell.previewImage else { return }
        DS.Haptic.medium()
        let peek = AppStoryboard.instantiate(StylePreviewViewController.self)
        peek.image = image
        peek.modalTransitionStyle = .crossDissolve
        peek.modalPresentationStyle = .overFullScreen
        present(peek, animated: true)
    }
}

extension WizardStyleViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: WizardStyleCell.reuseID, for: indexPath)
        guard let cell = cell as? WizardStyleCell else { return cell }
        let item = items[indexPath.item]
        if item.style == nil {
            cell.configureCustom(title: item.title, chosen: { if case .custom = session.style { return true }; return false }())
        } else {
            cell.configure(title: item.title, imagePath: item.imagePath, badge: item.badge,
                           chosen: item.style == session.style)
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        select(items[indexPath.item], at: indexPath)
    }
}

extension UIViewController {
    @objc func dismissPeek() { dismiss(animated: true) }
}
