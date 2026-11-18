import UIKit

/// Room / building tile (109×112). Selected: lime soft + 2 pt lime border + black check. Layout: Wizard.storyboard prototype.
final class WizardTileCell: DSAdaptiveCollectionViewCell {

    static let reuseID = "WizardTileCell"

    @IBOutlet private weak var tileView: UIView!
    @IBOutlet private weak var iconView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var checkView: UIView!
    @IBOutlet private weak var badgeView: UIView!
    @IBOutlet private weak var badgeLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        badgeLabel.text = "Detected".localized
        configureDetectedBadge()
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        iconView.image = nil
        iconView.contentMode = .scaleAspectFit
        transform = .identity
        alpha = 1
    }

    func configure(title: String, image: UIImage?) {
        titleLabel.text = title
        iconView.image = image
        accessibilityLabel = title
    }

    /// Icon size at the Figma reference scale: rooms 58×52 (Figma A/04 W2), building photos 40×48.
    /// Scaled here with the same factor as the rest of the tile (the constraints carry no ds.reference id).
    private var iconReferenceSize = CGSize(width: 40, height: 48)

    func setIconSize(_ size: CGSize) {
        iconReferenceSize = size
        setNeedsLayout()
    }

    override func layoutSubviews() {
        let scale = OnboardingLayout(size: dsAdaptiveReferenceSize).scale
        for constraint in iconView.constraints where constraint.firstItem === iconView && constraint.secondItem == nil {
            let target: CGFloat
            switch constraint.firstAttribute {
            case .width: target = (iconReferenceSize.width * scale).rounded()
            case .height: target = (iconReferenceSize.height * scale).rounded()
            default: continue
            }
            if abs(constraint.constant - target) > 0.5 { constraint.constant = target }
        }
        super.layoutSubviews()
    }

    /// Lime "Detected" pill with a sparkle (Figma A/04 W2): 20 pt high, text #17240D in both themes.
    private func configureDetectedBadge() {
        badgeView.backgroundColor = DS.Color.lime
        let ink = UIColor(red: 0x17 / 255, green: 0x24 / 255, blue: 0x0D / 255, alpha: 1)
        badgeLabel.textColor = ink
        let sparkle = UIImageView(image: UIImage(systemName: "sparkles",
                                                 withConfiguration: UIImage.SymbolConfiguration(pointSize: 8, weight: .semibold)))
        sparkle.tintColor = ink
        sparkle.contentMode = .scaleAspectFit
        sparkle.translatesAutoresizingMaskIntoConstraints = false
        badgeView.addSubview(sparkle)
        NSLayoutConstraint.activate([
            sparkle.leadingAnchor.constraint(equalTo: badgeView.leadingAnchor, constant: 7),
            sparkle.centerYAnchor.constraint(equalTo: badgeView.centerYAnchor),
            sparkle.widthAnchor.constraint(equalToConstant: 10),
            sparkle.heightAnchor.constraint(equalToConstant: 10)
        ])
    }

    func setImage(_ image: UIImage?, fill: Bool) {
        iconView.contentMode = fill ? .scaleAspectFill : .scaleAspectFit
        iconView.layer.cornerRadius = fill ? 8 : 0
        iconView.image = image
    }

    func setDetected(_ detected: Bool) {
        badgeView.isHidden = !detected
    }

    func setSelected(_ selected: Bool, animated: Bool) {
        let changes = {
            self.tileView.backgroundColor = selected ? DS.Color.limeSoft : DS.Color.surface
            self.tileView.layer.borderWidth = selected ? 2 : 0
            self.tileView.layer.borderColor = DS.Color.lime.cgColor
            self.titleLabel.font = DS.Font.geologica(selected ? .semiBold : .medium, self.titleLabel.font.pointSize)
            self.checkView.alpha = selected ? 1 : 0
            self.checkView.transform = selected ? .identity : CGAffineTransform(scaleX: 0.4, y: 0.4)
        }
        accessibilityTraits = selected ? [.button, .selected] : .button
        guard animated, !DS.Motion.reduceMotion else { changes(); return }
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0, animations: changes)
        if selected {
            tileView.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
            UIView.animate(withDuration: 0.45, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0) {
                self.tileView.transform = .identity
            }
        }
    }
}
