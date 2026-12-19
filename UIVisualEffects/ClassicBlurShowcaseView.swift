import UIKit

/// Demonstrates traditional `UIBlurEffect` styles (`.extraLight`, `.light`, `.dark`) paired with
/// `UIVibrancyEffect(blurEffect:)`.
final class ClassicBlurShowcaseView: PassthroughView {
    private struct ClassicPaneSpec {
        let style: UIBlurEffect.Style
        let title: String
        let symbolName: String
        let buttonLabel: String
    }

    private static let specs: [ClassicPaneSpec] = [
        ClassicPaneSpec(style: .extraLight, title: "Extra Light Blur", symbolName: "camera.fill", buttonLabel: "Camera"),
        ClassicPaneSpec(style: .light, title: "Light Blur", symbolName: "atom", buttonLabel: "Atom"),
        ClassicPaneSpec(style: .dark, title: "Dark Blur", symbolName: "bitcoinsign", buttonLabel: "Bitcoin"),
    ]

    let blurViews: [PassthroughVisualEffectView]
    let iconButtons: [UIButton]

    override init(frame: CGRect) {
        var createdBlurViews: [PassthroughVisualEffectView] = []
        var createdButtons: [UIButton] = []

        for (index, spec) in Self.specs.enumerated() {
            let (blurView, button) = Self.makeClassicPane(
                spec: spec,
                respectBottomSafeArea: index == Self.specs.count - 1
            )
            createdBlurViews.append(blurView)
            createdButtons.append(button)
        }

        blurViews = createdBlurViews
        iconButtons = createdButtons

        super.init(frame: frame)
        configureLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not implemented")
    }

    private func configureLayout() {
        let stack = PassthroughStackView(arrangedSubviews: blurViews)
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

    private static func makeClassicPane(
        spec: ClassicPaneSpec,
        respectBottomSafeArea: Bool
    ) -> (PassthroughVisualEffectView, UIButton) {
        let blurEffect = UIBlurEffect(style: spec.style)
        let blurView = PassthroughVisualEffectView(effect: blurEffect)

        // Pair `UIVibrancyEffect` with the same `UIBlurEffect` and add it to `blurView.contentView`
        let vibrancyView = PassthroughVisualEffectView(effect: UIVibrancyEffect(blurEffect: blurEffect))
        vibrancyView.translatesAutoresizingMaskIntoConstraints = false
        blurView.contentView.addSubview(vibrancyView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = spec.title
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8
        vibrancyView.contentView.addSubview(titleLabel)

        let button = makeVibrantIconButton(symbolName: spec.symbolName, accessibilityLabel: spec.buttonLabel)
        vibrancyView.contentView.addSubview(button)

        let bottomGuideAnchor = respectBottomSafeArea
            ? vibrancyView.safeAreaLayoutGuide.bottomAnchor
            : vibrancyView.contentView.bottomAnchor

        let buttonAreaGuide = UILayoutGuide()
        vibrancyView.contentView.addLayoutGuide(buttonAreaGuide)

        let centerYConstraint = button.centerYAnchor.constraint(equalTo: buttonAreaGuide.centerYAnchor)
        centerYConstraint.priority = .defaultHigh

        let preferredButtonHeight = button.heightAnchor.constraint(equalToConstant: 58)
        preferredButtonHeight.priority = .defaultHigh

        NSLayoutConstraint.activate([
            vibrancyView.topAnchor.constraint(equalTo: blurView.contentView.topAnchor),
            vibrancyView.leadingAnchor.constraint(equalTo: blurView.contentView.leadingAnchor),
            vibrancyView.trailingAnchor.constraint(equalTo: blurView.contentView.trailingAnchor),
            vibrancyView.bottomAnchor.constraint(equalTo: blurView.contentView.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: vibrancyView.contentView.topAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: vibrancyView.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: vibrancyView.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            buttonAreaGuide.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
            buttonAreaGuide.bottomAnchor.constraint(equalTo: bottomGuideAnchor, constant: -8),
            buttonAreaGuide.leadingAnchor.constraint(equalTo: vibrancyView.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            buttonAreaGuide.trailingAnchor.constraint(equalTo: vibrancyView.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            button.centerXAnchor.constraint(equalTo: vibrancyView.contentView.centerXAnchor),
            centerYConstraint,
            button.topAnchor.constraint(greaterThanOrEqualTo: buttonAreaGuide.topAnchor),
            button.bottomAnchor.constraint(lessThanOrEqualTo: buttonAreaGuide.bottomAnchor),
            preferredButtonHeight,
            button.heightAnchor.constraint(lessThanOrEqualTo: buttonAreaGuide.heightAnchor),
            button.widthAnchor.constraint(equalTo: button.heightAnchor),
        ])

        return (blurView, button)
    }

    private static func makeVibrantIconButton(symbolName: String, accessibilityLabel: String) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        // Template rendering discards the image's own colors so vibrancy can composite its alpha mask
        let iconImage = UIImage(
            systemName: symbolName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        )?.withRenderingMode(.alwaysTemplate)
        button.setImage(iconImage, for: .normal)
        button.accessibilityLabel = accessibilityLabel
        button.cornerConfiguration = .corners(radius: .fixed(14))
        button.layer.borderWidth = 1.5
        // Classic vibrancy composites only alpha, so opaque white keeps the border invariant across trait changes
        button.layer.borderColor = UIColor.white.cgColor

        button.addAction(UIAction { [weak button] _ in
            guard let button else { return }
            UIView.animate(withDuration: 0.12) {
                button.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
            } completion: { _ in
                UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.4) {
                    button.transform = .identity
                }
            }
        }, for: .touchUpInside)

        return button
    }
}
