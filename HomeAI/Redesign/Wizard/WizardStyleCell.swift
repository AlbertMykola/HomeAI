import UIKit

/// Style tile 109×136 r22 + title. Layout: Wizard.storyboard prototype.
final class WizardStyleCell: DSAdaptiveCollectionViewCell {

    static let reuseID = "WizardStyleCell"

    @IBOutlet private weak var tileView: UIView!
    @IBOutlet private weak var previewImageView: UIImageView!
    @IBOutlet private weak var popularBadge: UIView!
    @IBOutlet private weak var customStack: UIStackView!
    @IBOutlet private weak var customIconBox: UIView!
    @IBOutlet private weak var describeLabel: UILabel!
    @IBOutlet private weak var checkView: UIView!
    @IBOutlet private weak var titleLabel: UILabel!

    private var imagePath: String?
    var previewImage: UIImage? { previewImageView.image }
    private lazy var ownCard = OwnStyleCard()

    override func awakeFromNib() {
        super.awakeFromNib()
        describeLabel.text = "Describe".localized
        (popularBadge.subviews.first as? UILabel)?.text = "Popular".localized
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        previewImageView.image = nil
        imagePath = nil
        transform = .identity
        alpha = 1
    }

    func configure(title: String, imagePath: String?, badge: String?, chosen: Bool) {
        titleLabel.text = title
        accessibilityLabel = title
        customStack.isHidden = true
        ownCard.isHidden = true
        tileView.isHidden = false
        titleLabel.isHidden = false
        tileView.backgroundColor = DS.Color.surface
        popularBadge.isHidden = badge == nil
        if let badge { (popularBadge.subviews.first as? UILabel)?.text = badge }
        self.imagePath = imagePath
        if let imagePath {
            CatalogImage.load(imagePath) { [weak self] image in
                guard let self, self.imagePath == imagePath else { return }
                self.previewImageView.image = image
            }
        }
        setChosen(chosen, animated: false)
    }

    /// Figma A/04 W3 "Your own": dashed lime card over the tile and title area, white pencil disc, two lines of text.
    func configureCustom(title: String, chosen: Bool) {
        titleLabel.text = title
        accessibilityLabel = "Custom style — describe in your own words".localized
        customStack.isHidden = true
        popularBadge.isHidden = true
        previewImageView.image = nil
        tileView.isHidden = true
        titleLabel.isHidden = true
        if ownCard.superview == nil { contentView.addSubview(ownCard) }
        ownCard.isHidden = false
        ownCard.configure(title: title, subtitle: "Describe a look in your own words".localized)
        ownCard.setChosen(chosen)
        setChosen(chosen, animated: false)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !ownCard.isHidden, ownCard.superview != nil else { return }
        // Figma: 109×155 in a 109×158 cell.
        let width = contentView.bounds.width
        ownCard.frame = CGRect(x: 0, y: 0, width: width, height: min(contentView.bounds.height, width * 155 / 109))
    }

    func setChosen(_ chosen: Bool, animated: Bool) {
        let changes = {
            self.tileView.layer.borderWidth = chosen ? 3 : 0
            self.tileView.layer.borderColor = DS.Color.lime.cgColor
            self.titleLabel.font = DS.Font.geologica(chosen ? .semiBold : .medium, self.titleLabel.font.pointSize)
            self.checkView.alpha = chosen ? 1 : 0
            self.checkView.transform = chosen ? .identity : CGAffineTransform(scaleX: 0.4, y: 0.4)
        }
        accessibilityTraits = chosen ? [.button, .selected] : .button
        guard animated, !DS.Motion.reduceMotion else { changes(); return }
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0, animations: changes)
    }

    func spinCustomIcon() {
        guard !ownCard.isHidden, !DS.Motion.reduceMotion else { return }
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = Double.pi
        spin.duration = 0.5
        spin.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        ownCard.iconView.layer.add(spin, forKey: "spin")
    }
}

/// "Your own" style card (Figma A/04 W3), laid out proportionally to its width (Figma 109 pt).
private final class OwnStyleCard: UIView {
    let iconView = UIView()
    private let pencil = UIImageView(image: UIImage(systemName: "pencil"))
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let border = CAShapeLayer()
    private var chosen = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        // #60B324 at 20 % over the page, #8AC629 dashed outline.
        backgroundColor = UIColor(red: 0x60 / 255, green: 0xB3 / 255, blue: 0x24 / 255, alpha: 0.2)
        layer.addSublayer(border)
        border.fillColor = UIColor.clear.cgColor
        iconView.backgroundColor = .white
        pencil.tintColor = UIColor(red: 0x73 / 255, green: 0xAB / 255, blue: 0x19 / 255, alpha: 1)
        pencil.contentMode = .scaleAspectFit
        titleLabel.textAlignment = .center
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 2
        [iconView, titleLabel, subtitleLabel].forEach(addSubview)
        iconView.addSubview(pencil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, subtitle: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        setNeedsLayout()
    }

    func setChosen(_ chosen: Bool) {
        self.chosen = chosen
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let k = bounds.width / 109
        let radius = 15.27 * k
        layer.cornerRadius = radius
        let inset = (chosen ? 1.5 : 0.52) * k
        border.frame = bounds
        border.path = UIBezierPath(roundedRect: bounds.insetBy(dx: inset, dy: inset), cornerRadius: radius - inset).cgPath
        border.lineWidth = (chosen ? 3 : 1.04) * k
        border.lineDashPattern = chosen ? nil : [NSNumber(value: Double(3.47 * k)), NSNumber(value: Double(2.78 * k))]
        border.strokeColor = (chosen ? DS.Color.lime : UIColor(red: 0x8A / 255, green: 0xC6 / 255, blue: 0x29 / 255, alpha: 1)).cgColor
        let disc = 36.08 * k
        iconView.frame = CGRect(x: (bounds.width - disc) / 2, y: 34.5 * k, width: disc, height: disc)
        iconView.layer.cornerRadius = disc / 2
        pencil.frame = iconView.bounds.insetBy(dx: 10 * k, dy: 10 * k)
        pencil.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 13 * k, weight: .medium)
        titleLabel.font = DS.Font.geologica(.bold, 11.8 * k)
        // Figma (light): black and black 45 %; dark mode uses the primary text color so it stays readable.
        titleLabel.textColor = DS.Color.textPrimary
        titleLabel.frame = CGRect(x: 4 * k, y: 77.5 * k, width: bounds.width - 8 * k, height: 15 * k)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.minimumLineHeight = 11.2 * k
        paragraph.maximumLineHeight = 11.2 * k
        subtitleLabel.attributedText = NSAttributedString(string: subtitleLabel.attributedText?.string ?? subtitleLabel.text ?? "", attributes: [
            .font: DS.Font.geologica(.regular, 8.33 * k), .foregroundColor: UIColor { DS.Color.textPrimary.resolvedColor(with: $0).withAlphaComponent(0.45) },
            .paragraphStyle: paragraph
        ])
        subtitleLabel.frame = CGRect(x: 12 * k, y: 98.5 * k, width: bounds.width - 24 * k, height: 24 * k)
    }
}
