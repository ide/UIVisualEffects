import UIKit

/// Demonstrates adaptive system materials (`UIBlurEffect.Style`) paired with
/// `UIVibrancyEffect(blurEffect:style:)` for labels, fills, and separators.
final class MaterialsShowcaseView: PassthroughView {
    private struct MaterialSpec {
        let style: UIBlurEffect.Style
        let title: String
        let apiName: String
        let symbolName: String
    }

    private static let specs: [MaterialSpec] = [
        MaterialSpec(style: .systemUltraThinMaterial, title: "Ultra Thin Material", apiName: ".systemUltraThinMaterial", symbolName: "square.stack.3d.up"),
        MaterialSpec(style: .systemThinMaterial, title: "Thin Material", apiName: ".systemThinMaterial", symbolName: "square.stack.3d.down.right"),
        MaterialSpec(style: .systemMaterial, title: "System Material", apiName: ".systemMaterial", symbolName: "rectangle.on.rectangle"),
        MaterialSpec(style: .systemThickMaterial, title: "Thick Material", apiName: ".systemThickMaterial", symbolName: "square.fill.on.square.fill"),
    ]

    let materialBlurViews: [PassthroughVisualEffectView]

    override init(frame: CGRect) {
        materialBlurViews = Self.specs.enumerated().map { index, spec in
            Self.makeMaterialBand(spec: spec, respectBottomSafeArea: index == Self.specs.count - 1)
        }
        super.init(frame: frame)
        configureLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not implemented")
    }

    private func configureLayout() {
        let stack = PassthroughStackView(arrangedSubviews: materialBlurViews)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.distribution = .fillEqually
        stack.spacing = 0
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    private static func makeMaterialBand(
        spec: MaterialSpec,
        respectBottomSafeArea: Bool
    ) -> PassthroughVisualEffectView {
        let blurEffect = UIBlurEffect(style: spec.style)
        let blurView = PassthroughVisualEffectView(effect: blurEffect)

        // Add each vibrancy view inside `blurView.contentView` using the exact `UIBlurEffect`
        // that configured the parent blur view so UIKit composites them together
        let separatorVibrancyView = PassthroughVisualEffectView(
            effect: UIVibrancyEffect(blurEffect: blurEffect, style: .separator)
        )
        separatorVibrancyView.translatesAutoresizingMaskIntoConstraints = false
        let separatorLine = PassthroughView()
        separatorLine.translatesAutoresizingMaskIntoConstraints = false
        // System material vibrancy styles other than `.label` read only the subview's alpha channel
        separatorLine.backgroundColor = .white
        separatorVibrancyView.contentView.addSubview(separatorLine)
        blurView.contentView.addSubview(separatorVibrancyView)

        let fillVibrancyView = PassthroughVisualEffectView(
            effect: UIVibrancyEffect(blurEffect: blurEffect, style: .fill)
        )
        fillVibrancyView.translatesAutoresizingMaskIntoConstraints = false
        let badgeFill = PassthroughView()
        badgeFill.translatesAutoresizingMaskIntoConstraints = false
        badgeFill.backgroundColor = .white
        badgeFill.cornerConfiguration = .capsule()
        fillVibrancyView.contentView.addSubview(badgeFill)
        blurView.contentView.addSubview(fillVibrancyView)

        let secondaryVibrancyView = PassthroughVisualEffectView(
            effect: UIVibrancyEffect(blurEffect: blurEffect, style: .secondaryLabel)
        )
        secondaryVibrancyView.translatesAutoresizingMaskIntoConstraints = false
        let subtitleLabel = UILabel()
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.text = spec.apiName
        subtitleLabel.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .monospacedSystemFont(ofSize: 13, weight: .regular)
        )
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.numberOfLines = 0
        subtitleLabel.textColor = .secondaryLabel
        secondaryVibrancyView.contentView.addSubview(subtitleLabel)
        blurView.contentView.addSubview(secondaryVibrancyView)

        // Share one `.label` vibrancy view across the title and badge symbol, layered above `fillVibrancyView`
        let labelVibrancyView = PassthroughVisualEffectView(
            effect: UIVibrancyEffect(blurEffect: blurEffect, style: .label)
        )
        labelVibrancyView.translatesAutoresizingMaskIntoConstraints = false
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = spec.title
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.textColor = .label
        titleLabel.setContentCompressionResistancePriority(UILayoutPriority(751), for: .vertical)
        labelVibrancyView.contentView.addSubview(titleLabel)

        // Vibrancy requires template rendering so UIKit can tint the image's alpha mask
        let iconImage = UIImage(
            systemName: spec.symbolName,
            withConfiguration: UIImage.SymbolConfiguration(textStyle: .title3)
        )?.withRenderingMode(.alwaysTemplate)
        let iconView = UIImageView(image: iconImage)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.tintColor = .label
        iconView.contentMode = .scaleAspectFit
        labelVibrancyView.contentView.addSubview(iconView)
        blurView.contentView.addSubview(labelVibrancyView)

        let contentGuide = UILayoutGuide()
        blurView.contentView.addLayoutGuide(contentGuide)

        let bottomGuideAnchor = respectBottomSafeArea
            ? blurView.safeAreaLayoutGuide.bottomAnchor
            : blurView.contentView.bottomAnchor

        let textGuide = UILayoutGuide()
        blurView.contentView.addLayoutGuide(textGuide)

        NSLayoutConstraint.activate([
            separatorVibrancyView.topAnchor.constraint(equalTo: blurView.contentView.topAnchor),
            separatorVibrancyView.leadingAnchor.constraint(equalTo: blurView.contentView.leadingAnchor),
            separatorVibrancyView.trailingAnchor.constraint(equalTo: blurView.contentView.trailingAnchor),
            separatorVibrancyView.heightAnchor.constraint(equalToConstant: 1),
            separatorLine.topAnchor.constraint(equalTo: separatorVibrancyView.contentView.topAnchor),
            separatorLine.leadingAnchor.constraint(equalTo: separatorVibrancyView.contentView.leadingAnchor),
            separatorLine.trailingAnchor.constraint(equalTo: separatorVibrancyView.contentView.trailingAnchor),
            separatorLine.bottomAnchor.constraint(equalTo: separatorVibrancyView.contentView.bottomAnchor),

            contentGuide.topAnchor.constraint(equalTo: blurView.contentView.topAnchor, constant: 6),
            contentGuide.bottomAnchor.constraint(equalTo: bottomGuideAnchor, constant: -6),
            contentGuide.leadingAnchor.constraint(equalTo: blurView.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            contentGuide.trailingAnchor.constraint(equalTo: blurView.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            fillVibrancyView.trailingAnchor.constraint(equalTo: contentGuide.trailingAnchor),
            fillVibrancyView.centerYAnchor.constraint(equalTo: contentGuide.centerYAnchor),
            fillVibrancyView.widthAnchor.constraint(equalToConstant: 44),
            fillVibrancyView.heightAnchor.constraint(equalToConstant: 44),
            badgeFill.topAnchor.constraint(equalTo: fillVibrancyView.contentView.topAnchor),
            badgeFill.leadingAnchor.constraint(equalTo: fillVibrancyView.contentView.leadingAnchor),
            badgeFill.trailingAnchor.constraint(equalTo: fillVibrancyView.contentView.trailingAnchor),
            badgeFill.bottomAnchor.constraint(equalTo: fillVibrancyView.contentView.bottomAnchor),

            labelVibrancyView.topAnchor.constraint(equalTo: contentGuide.topAnchor),
            labelVibrancyView.leadingAnchor.constraint(equalTo: contentGuide.leadingAnchor),
            labelVibrancyView.trailingAnchor.constraint(equalTo: contentGuide.trailingAnchor),
            labelVibrancyView.bottomAnchor.constraint(equalTo: contentGuide.bottomAnchor),

            iconView.centerXAnchor.constraint(equalTo: fillVibrancyView.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: fillVibrancyView.centerYAnchor),

            textGuide.leadingAnchor.constraint(equalTo: contentGuide.leadingAnchor),
            textGuide.trailingAnchor.constraint(equalTo: fillVibrancyView.leadingAnchor, constant: -12),
            textGuide.centerYAnchor.constraint(equalTo: contentGuide.centerYAnchor),
            textGuide.topAnchor.constraint(greaterThanOrEqualTo: contentGuide.topAnchor),
            textGuide.bottomAnchor.constraint(lessThanOrEqualTo: contentGuide.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: textGuide.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: textGuide.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: textGuide.trailingAnchor),

            secondaryVibrancyView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            secondaryVibrancyView.leadingAnchor.constraint(equalTo: textGuide.leadingAnchor),
            secondaryVibrancyView.trailingAnchor.constraint(equalTo: textGuide.trailingAnchor),
            secondaryVibrancyView.bottomAnchor.constraint(equalTo: textGuide.bottomAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: secondaryVibrancyView.contentView.topAnchor),
            subtitleLabel.leadingAnchor.constraint(equalTo: secondaryVibrancyView.contentView.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: secondaryVibrancyView.contentView.trailingAnchor),
            subtitleLabel.bottomAnchor.constraint(equalTo: secondaryVibrancyView.contentView.bottomAnchor),
        ])

        return blurView
    }
}
