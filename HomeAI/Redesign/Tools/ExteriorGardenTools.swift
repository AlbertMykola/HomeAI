import UIKit

/// A/07 · T1 Exterior: facade style (image tiles, every exterior style), light, keep structure. Layout: Tools.storyboard.
final class ExteriorToolViewController: ToolStepViewController {

    @IBOutlet private weak var facadeTitleLabel: UILabel!
    @IBOutlet private weak var facadeCollectionView: UICollectionView!
    @IBOutlet private weak var facadeHeight: NSLayoutConstraint!
    @IBOutlet private weak var lightTitleLabel: UILabel!
    @IBOutlet private var lightControls: [DSPressableControl]!
    @IBOutlet private var lightRings: [UIView]!
    @IBOutlet private var lightChecks: [UIView]!
    @IBOutlet private var lightLabels: [UILabel]!
    @IBOutlet private weak var keepTitleLabel: UILabel!
    @IBOutlet private weak var keepSubtitleLabel: UILabel!
    @IBOutlet private weak var keepSwitch: UISwitch!

    /// Figma A/07 T1: nine facades in a 3-column grid. A preset from elsewhere (Inspiration, Change style) that is
    /// not among them is appended so it stays selectable.
    private static let figmaStyles: [StyleExteriorType] = [.christmas, .farmhouse, .scandinavian, .mediterranean,
                                                            .contemporary, .craftsman, .coastal, .japanese, .colonial]
    private var styles = ExteriorToolViewController.figmaStyles
    private static let lights = ["natural daylight", "warm golden hour light, low sun", "dusk with warm exterior lighting on"]

    private var selected = 1   // Farmhouse, as in Figma
    private var light = 1

    override var styleTitleForGeneration: String? { styles[selected].name }

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.text = "Exterior style".localized
        subtitleLabel.text = "The shape of your house stays. We change materials, colors and planting.".localized
        facadeTitleLabel.text = "Facade style".localized
        lightTitleLabel.text = "Light (time of day)".localized
        keepTitleLabel.text = "Keep structure".localized
        keepSubtitleLabel.text = "Roof, windows and doors stay in place".localized
        if case .exterior(let preset)? = session.style, preset != .noStyle, preset != .custom {
            if !styles.contains(preset) { styles.append(preset) }
            selected = styles.firstIndex(of: preset) ?? selected
        }
        let lightTitles = ["Day", "Golden hour", "Dusk"]
        lightLabels.sorted { $0.tag < $1.tag }.enumerated().forEach { $1.text = lightTitles[$0].localized }
        facadeCollectionView.prepareTileGrid()
        facadeCollectionView.dataSource = self
        facadeCollectionView.delegate = self
        applyLight(animated: false)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Figma: 109×72 tiles, 13 pt apart, 3 per row.
        facadeCollectionView.layoutTileGrid(facadeHeight, columns: 3, aspect: 72 / 109, count: styles.count,
                                            metrics: OnboardingLayout(size: view.dsLayoutSize))
    }

    @IBAction private func didTapLight(_ sender: UIControl) {
        light = sender.tag
        DS.Haptic.selection()
        applyLight(animated: true)
    }

    private func applyLight(animated: Bool) {
        let changes = {
            self.lightRings.forEach { $0.alpha = $0.tag == self.light ? 1 : 0 }
            self.lightChecks.forEach { $0.alpha = $0.tag == self.light ? 1 : 0 }
        }
        lightLabels.forEach { $0.font = DS.Font.geologica($0.tag == light ? .semiBold : .regular, $0.font.pointSize) }
        animated ? UIView.animate(withDuration: 0.25, animations: changes) : changes()
    }

    override func configure(_ manager: GemeniPromptManager) {
        super.configure(manager)
        manager.updateStyle(.exterior(styles[selected]))
        if case .building(let b) = session.place { manager.updateExteriorType(b) } else { manager.updateExteriorType(.house) }
        manager.updateDesignMode(keepSwitch.isOn ? .structuralPreservation : .renovationDesign)
        manager.updateExtraDetails("Lighting: \(Self.lights[light]).")
    }
}

extension ExteriorToolViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { styles.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MaterialTileCell.reuseID, for: indexPath)
        let style = styles[indexPath.item]
        (cell as? MaterialTileCell)?.configure(title: style.name, imagePath: style.toolImage, selected: indexPath.item == selected)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selected = indexPath.item
        DS.Haptic.selection()
        collectionView.visibleCells.compactMap { $0 as? MaterialTileCell }.forEach { cell in
            if let ip = collectionView.indexPath(for: cell) { cell.setChosen(ip.item == selected, animated: true) }
        }
    }
}

/// A/07 · T2 Garden: styles, season, keep paths & patio. Layout: Tools.storyboard.
final class GardenToolViewController: ToolStepViewController {

    @IBOutlet private weak var styleTitleLabel: UILabel!
    @IBOutlet private weak var stylesCollectionView: UICollectionView!
    @IBOutlet private weak var stylesHeight: NSLayoutConstraint!
    @IBOutlet private weak var seasonTitleLabel: UILabel!
    @IBOutlet private var seasonChips: [DSChipControl]!
    @IBOutlet private weak var keepTitleLabel: UILabel!
    @IBOutlet private weak var keepSubtitleLabel: UILabel!
    @IBOutlet private weak var keepSwitch: UISwitch!

    /// Figma A/07 T2: four styles in a 2-column grid; a preset from elsewhere is appended so it stays selectable.
    private var styles: [GardenType] = [.modern, .japaneese, .cottage, .tropical]
    private var selected = 0   // Modern, as in Figma
    private var season = 1

    override var styleTitleForGeneration: String? { styles[selected].name }

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.text = "Garden style".localized
        subtitleLabel.text = "Plants, paths and lighting for your yard.".localized
        styleTitleLabel.text = "Garden style".localized
        seasonTitleLabel.text = "Season".localized
        keepTitleLabel.text = "Keep paths & patio".localized
        keepSubtitleLabel.text = "Hardscape stays, we redo planting".localized
        setChipTitles(seasonChips, ["Spring", "Summer", "Autumn", "Winter"].map(\.localized))
        if case .garden(let preset)? = session.style, preset != .noStyle, preset != .custom {
            if !styles.contains(preset) { styles.append(preset) }
            selected = styles.firstIndex(of: preset) ?? selected
        }
        selectChip(seasonChips, tag: season)

        stylesCollectionView.prepareTileGrid()
        stylesCollectionView.dataSource = self
        stylesCollectionView.delegate = self
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Figma: 170×110 tiles, 13 pt apart, 2 per row.
        stylesCollectionView.layoutTileGrid(stylesHeight, columns: 2, aspect: 110 / 170, count: styles.count,
                                            metrics: OnboardingLayout(size: view.dsLayoutSize))
    }

    @IBAction private func didTapSeason(_ sender: UIControl) {
        season = sender.tag
        DS.Haptic.selection()
        selectChip(seasonChips, tag: season)
    }

    override func configure(_ manager: GemeniPromptManager) {
        super.configure(manager)
        manager.updateStyle(.garden(styles[selected].name))
        manager.updateDesignMode(keepSwitch.isOn ? .structuralPreservation : .renovationDesign)
        let seasons = ["spring blossom", "lush summer greenery", "autumn foliage colors", "winter planting with evergreens"]
        manager.updateExtraDetails("Season: \(seasons[season])." + (keepSwitch.isOn ? " Keep existing paths, patio and hardscape." : ""))
    }
}

extension GardenToolViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { styles.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MaterialTileCell.reuseID, for: indexPath)
        (cell as? MaterialTileCell)?.configure(title: styles[indexPath.item].name, imagePath: styles[indexPath.item].toolImage,
                                               selected: indexPath.item == selected)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selected = indexPath.item
        DS.Haptic.selection()
        collectionView.visibleCells.compactMap { $0 as? MaterialTileCell }.forEach { cell in
            if let ip = collectionView.indexPath(for: cell) { cell.setChosen(ip.item == selected, animated: true) }
        }
    }
}

/// Tile with image (r18), lime ring + check when chosen, title below. Layout: MaterialTileCell.xib.
final class MaterialTileCell: DSAdaptiveCollectionViewCell {
    static let reuseID = "MaterialTileCell"

    @IBOutlet private weak var thumbImageView: UIImageView!
    @IBOutlet private weak var ringView: UIView!
    @IBOutlet private weak var checkView: UIView!
    @IBOutlet private weak var titleLabel: UILabel!
    private var path: String?

    override func prepareForReuse() {
        super.prepareForReuse()
        thumbImageView.image = nil
    }

    func configure(title: String, imagePath: String?, image: UIImage? = nil, selected: Bool) {
        titleLabel.text = title
        isAccessibilityElement = true
        accessibilityLabel = title
        path = imagePath
        thumbImageView.image = image
        if let imagePath {
            CatalogImage.load(imagePath) { [weak self] img in
                guard self?.path == imagePath else { return }
                self?.thumbImageView.image = img
            }
        }
        setChosen(selected, animated: false)
    }

    func setChosen(_ chosen: Bool, animated: Bool) {
        let changes = {
            self.ringView.alpha = chosen ? 1 : 0
            self.checkView.alpha = chosen ? 1 : 0
            self.checkView.transform = chosen ? .identity : CGAffineTransform(scaleX: 0.4, y: 0.4)
        }
        titleLabel.font = DS.Font.geologica(chosen ? .semiBold : .regular, titleLabel.font.pointSize)
        accessibilityTraits = chosen ? [.button, .selected] : .button
        animated ? UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0,
                                  animations: changes) : changes()
    }
}

private extension UICollectionView {
    /// Vertical, non-scrolling style grid (Figma A/07): the section grows to fit every tile.
    func prepareTileGrid() {
        contentInsetAdjustmentBehavior = .never
        isScrollEnabled = false
        showsHorizontalScrollIndicator = false
        (collectionViewLayout as? UICollectionViewFlowLayout)?.scrollDirection = .vertical
    }

    /// Tiles fill the collection's width (the storyboard already insets it 20 pt), 13 pt apart;
    /// title row (6 pt gap + 18 pt label) under each tile.
    func layoutTileGrid(_ height: NSLayoutConstraint, columns: Int, aspect: CGFloat, count: Int, metrics: OnboardingLayout) {
        // On a posture/rotation change the controller lays out before this nested view: settle its width first.
        superview?.layoutIfNeeded()
        guard let flow = collectionViewLayout as? UICollectionViewFlowLayout, bounds.width > 0 else { return }
        let gap = metrics.value(13)
        let columnCount = CGFloat(columns)
        let width = floor((bounds.width - gap * (columnCount - 1)) / columnCount)
        let item = CGSize(width: width, height: ceil(width * aspect + metrics.value(24)))
        if flow.itemSize != item { flow.itemSize = item }
        flow.sectionInset = .zero
        flow.minimumInteritemSpacing = gap
        flow.minimumLineSpacing = metrics.value(10)
        let rows = CGFloat((count + columns - 1) / columns)
        let value = rows * item.height + (rows - 1) * flow.minimumLineSpacing
        if abs(height.constant - value) > 0.5 { height.constant = value }
    }
}
