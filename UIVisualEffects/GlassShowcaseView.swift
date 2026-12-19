import UIKit

/// Demonstrates `UIGlassEffect` (`.regular`, `.clear`, `isInteractive`, `tintColor`) and
/// `UIGlassContainerEffect` (`spacing`).
final class GlassShowcaseView: PassthroughView {
    private struct TintOption {
        let name: String
        let apiDescription: String
        let color: UIColor?
        let swatchColor: UIColor
    }

    private static let tintOptions: [TintOption] = [
        TintOption(name: "Cyan", apiDescription: ".systemCyan", color: UIColor.systemCyan.withAlphaComponent(0.42), swatchColor: .systemCyan),
        TintOption(name: "Indigo", apiDescription: ".systemIndigo", color: UIColor.systemIndigo.withAlphaComponent(0.42), swatchColor: .systemIndigo),
        TintOption(name: "Orange", apiDescription: ".systemOrange", color: UIColor.systemOrange.withAlphaComponent(0.42), swatchColor: .systemOrange),
        TintOption(name: "None", apiDescription: "nil", color: nil, swatchColor: .secondarySystemFill),
    ]

    let regularGlassView: PassthroughVisualEffectView
    let clearGlassView: PassthroughVisualEffectView
    let interactiveGlassView: UIVisualEffectView
    let glassContainerView: PassthroughVisualEffectView
    private(set) var containerGlassItemViews: [UIVisualEffectView] = []
    private(set) var selectedTintIndex = 0
    private(set) var isContainerMerged = true

    private let tintDetailLabel = UILabel()
    private var tintSwatchButtons: [UIButton] = []
    private let containerItemsStack = PassthroughStackView()
    private let mergeToggleButton = UIButton(type: .system)

    private static let containerMergeSpacing: CGFloat = 28
    private static let mergedItemGap: CGFloat = 8
    private static let separatedItemGap: CGFloat = 32

    override init(frame: CGRect) {
        regularGlassView = Self.makeStyleCard(
            style: .regular,
            symbolName: "sparkles",
            title: "Regular Glass",
            subtitle: ".regular"
        )
        clearGlassView = Self.makeStyleCard(
            style: .clear,
            symbolName: "drop",
            title: "Clear Glass",
            subtitle: ".clear"
        )

        let interactiveEffect = Self.makeInteractiveGlassEffect(tintColor: Self.tintOptions[0].color)
        interactiveGlassView = UIVisualEffectView(effect: interactiveEffect)

        let containerEffect = UIGlassContainerEffect()
        containerEffect.spacing = Self.containerMergeSpacing
        glassContainerView = PassthroughVisualEffectView(effect: containerEffect)

        super.init(frame: frame)
        configureLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not implemented")
    }

    func selectTint(at index: Int, animated: Bool = true) {
        guard Self.tintOptions.indices.contains(index) else { return }
        selectedTintIndex = index
        let option = Self.tintOptions[index]
        let updatedEffect = Self.makeInteractiveGlassEffect(tintColor: option.color)

        let applyChanges = {
            self.interactiveGlassView.effect = updatedEffect
        }
        if animated {
            UIView.animate(withDuration: 0.3, delay: 0, options: [.beginFromCurrentState]) {
                applyChanges()
            }
        } else {
            applyChanges()
        }
        updateTintUI()
    }

    func toggleContainerMerge(animated: Bool = true) {
        isContainerMerged.toggle()
        let targetSpacing = isContainerMerged ? Self.mergedItemGap : Self.separatedItemGap
        let applyChanges = {
            self.containerItemsStack.spacing = targetSpacing
            self.glassContainerView.layoutIfNeeded()
        }
        if animated {
            UIView.animate(
                withDuration: 0.45,
                delay: 0,
                usingSpringWithDamping: 0.82,
                initialSpringVelocity: 0.2
            ) {
                applyChanges()
            }
        } else {
            applyChanges()
        }
        updateMergeToggleTitle()
    }

    private func configureLayout() {
        let mainStack = PassthroughStackView()
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.spacing = 10
        mainStack.alignment = .fill
        addSubview(mainStack)

        let comparisonRow = PassthroughStackView(arrangedSubviews: [regularGlassView, clearGlassView])
        comparisonRow.axis = .horizontal
        comparisonRow.spacing = 12
        comparisonRow.distribution = .fillEqually
        mainStack.addArrangedSubview(comparisonRow)

        configureInteractiveCard()
        mainStack.addArrangedSubview(interactiveGlassView)

        configureGlassContainerRow()
        mainStack.addArrangedSubview(glassContainerView)

        let preferredWidth = mainStack.widthAnchor.constraint(
            equalTo: safeAreaLayoutGuide.widthAnchor,
            constant: -32
        )
        preferredWidth.priority = .defaultHigh

        NSLayoutConstraint.activate([
            mainStack.centerXAnchor.constraint(equalTo: safeAreaLayoutGuide.centerXAnchor),
            mainStack.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
            mainStack.widthAnchor.constraint(lessThanOrEqualToConstant: 560),
            preferredWidth,
            mainStack.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            mainStack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    private func configureInteractiveCard() {
        interactiveGlassView.cornerConfiguration = .corners(radius: .fixed(24))

        let titleLabel = UILabel()
        titleLabel.text = "Interactive Tinted Glass"
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        tintDetailLabel.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .monospacedSystemFont(ofSize: 13, weight: .regular)
        )
        tintDetailLabel.adjustsFontForContentSizeCategory = true
        tintDetailLabel.textColor = .secondaryLabel
        tintDetailLabel.numberOfLines = 0

        let swatchRow = UIStackView()
        swatchRow.axis = .horizontal
        swatchRow.spacing = 12
        swatchRow.alignment = .center

        for (index, option) in Self.tintOptions.enumerated() {
            // Use `.custom` so setting `isSelected` does not draw a system button selection box over the swatch
            let button = UIButton(type: .custom)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.backgroundColor = option.swatchColor
            button.tintColor = option.color == nil ? .label : .white
            button.cornerConfiguration = .capsule()
            button.layer.borderWidth = 1.5
            button.layer.borderColor = UIColor.white.withAlphaComponent(0.65).cgColor
            button.accessibilityLabel = "\(option.name) glass tint"
            button.addAction(UIAction { [weak self] _ in
                self?.selectTint(at: index, animated: true)
            }, for: .touchUpInside)

            NSLayoutConstraint.activate([
                button.widthAnchor.constraint(equalToConstant: 34),
                button.heightAnchor.constraint(equalToConstant: 34),
            ])
            tintSwatchButtons.append(button)
            swatchRow.addArrangedSubview(button)
        }

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        swatchRow.addArrangedSubview(spacer)

        let cardStack = UIStackView(arrangedSubviews: [titleLabel, tintDetailLabel, swatchRow])
        cardStack.translatesAutoresizingMaskIntoConstraints = false
        cardStack.axis = .vertical
        cardStack.spacing = 6
        interactiveGlassView.contentView.addSubview(cardStack)

        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: interactiveGlassView.contentView.topAnchor, constant: 12),
            cardStack.leadingAnchor.constraint(equalTo: interactiveGlassView.contentView.leadingAnchor, constant: 14),
            cardStack.trailingAnchor.constraint(equalTo: interactiveGlassView.contentView.trailingAnchor, constant: -14),
            cardStack.bottomAnchor.constraint(equalTo: interactiveGlassView.contentView.bottomAnchor, constant: -12),
        ])

        updateTintUI()
    }

    private func configureGlassContainerRow() {
        containerItemsStack.translatesAutoresizingMaskIntoConstraints = false
        containerItemsStack.axis = .horizontal
        containerItemsStack.alignment = .center
        containerItemsStack.spacing = Self.mergedItemGap

        // Nest individual `UIGlassEffect` views inside `glassContainerView.contentView` so UIKit
        // renders and optically merges adjacent glass shapes in one pass
        let symbols: [(name: String, label: String)] = [
            ("camera.fill", "Camera"),
            ("atom", "Atom"),
            ("sparkles", "Sparkles"),
        ]

        var itemViews: [UIVisualEffectView] = []
        for symbol in symbols {
            let itemEffect = UIGlassEffect(style: .regular)
            itemEffect.isInteractive = true
            let itemGlassView = UIVisualEffectView(effect: itemEffect)
            itemGlassView.translatesAutoresizingMaskIntoConstraints = false
            itemGlassView.cornerConfiguration = .capsule()

            let button = UIButton(type: .system)
            button.translatesAutoresizingMaskIntoConstraints = false
            let image = UIImage(
                systemName: symbol.name,
                withConfiguration: UIImage.SymbolConfiguration(textStyle: .title3)
            )?.withRenderingMode(.alwaysTemplate)
            button.setImage(image, for: .normal)
            button.tintColor = .label
            button.accessibilityLabel = symbol.label
            itemGlassView.contentView.addSubview(button)

            NSLayoutConstraint.activate([
                itemGlassView.widthAnchor.constraint(equalToConstant: 52),
                itemGlassView.heightAnchor.constraint(equalToConstant: 52),
                button.topAnchor.constraint(equalTo: itemGlassView.contentView.topAnchor),
                button.bottomAnchor.constraint(equalTo: itemGlassView.contentView.bottomAnchor),
                button.leadingAnchor.constraint(equalTo: itemGlassView.contentView.leadingAnchor),
                button.trailingAnchor.constraint(equalTo: itemGlassView.contentView.trailingAnchor),
            ])

            containerItemsStack.addArrangedSubview(itemGlassView)
            itemViews.append(itemGlassView)
        }

        let toggleEffect = UIGlassEffect(style: .regular)
        toggleEffect.isInteractive = true
        let toggleGlassView = UIVisualEffectView(effect: toggleEffect)
        toggleGlassView.translatesAutoresizingMaskIntoConstraints = false
        toggleGlassView.cornerConfiguration = .capsule()

        mergeToggleButton.translatesAutoresizingMaskIntoConstraints = false
        mergeToggleButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        mergeToggleButton.titleLabel?.adjustsFontForContentSizeCategory = true
        mergeToggleButton.tintColor = .label
        mergeToggleButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        mergeToggleButton.addAction(UIAction { [weak self] _ in
            self?.toggleContainerMerge(animated: true)
        }, for: .touchUpInside)
        toggleGlassView.contentView.addSubview(mergeToggleButton)

        NSLayoutConstraint.activate([
            toggleGlassView.heightAnchor.constraint(greaterThanOrEqualToConstant: 52),
            mergeToggleButton.topAnchor.constraint(equalTo: toggleGlassView.contentView.topAnchor, constant: 10),
            mergeToggleButton.bottomAnchor.constraint(equalTo: toggleGlassView.contentView.bottomAnchor, constant: -10),
            mergeToggleButton.leadingAnchor.constraint(equalTo: toggleGlassView.contentView.leadingAnchor, constant: 16),
            mergeToggleButton.trailingAnchor.constraint(equalTo: toggleGlassView.contentView.trailingAnchor, constant: -16),
        ])

        containerItemsStack.addArrangedSubview(toggleGlassView)
        itemViews.append(toggleGlassView)
        containerGlassItemViews = itemViews

        glassContainerView.contentView.addSubview(containerItemsStack)

        NSLayoutConstraint.activate([
            containerItemsStack.topAnchor.constraint(equalTo: glassContainerView.contentView.topAnchor, constant: 4),
            containerItemsStack.bottomAnchor.constraint(equalTo: glassContainerView.contentView.bottomAnchor, constant: -4),
            containerItemsStack.centerXAnchor.constraint(equalTo: glassContainerView.contentView.centerXAnchor),
            containerItemsStack.leadingAnchor.constraint(greaterThanOrEqualTo: glassContainerView.contentView.leadingAnchor),
            containerItemsStack.trailingAnchor.constraint(lessThanOrEqualTo: glassContainerView.contentView.trailingAnchor),
        ])

        updateMergeToggleTitle()
    }

    private func updateTintUI() {
        let currentOption = Self.tintOptions[selectedTintIndex]
        tintDetailLabel.text = "tint: \(currentOption.apiDescription) · interactive"

        let checkmark = UIImage(
            systemName: "checkmark",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        )?.withRenderingMode(.alwaysTemplate)
        let slash = UIImage(
            systemName: "slash.circle",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        )?.withRenderingMode(.alwaysTemplate)

        for (index, button) in tintSwatchButtons.enumerated() {
            let isSelected = index == selectedTintIndex
            button.isSelected = isSelected
            button.layer.borderWidth = isSelected ? 2.5 : 1.5
            button.layer.borderColor = UIColor.white.withAlphaComponent(isSelected ? 0.95 : 0.6).cgColor
            if isSelected {
                button.setImage(checkmark, for: .normal)
            } else if Self.tintOptions[index].color == nil {
                button.setImage(slash, for: .normal)
            } else {
                button.setImage(nil, for: .normal)
            }
        }
    }

    private func updateMergeToggleTitle() {
        mergeToggleButton.setTitle(isContainerMerged ? "Separate" : "Merge", for: .normal)
    }

    private static func makeInteractiveGlassEffect(tintColor: UIColor?) -> UIGlassEffect {
        let effect = UIGlassEffect(style: .regular)
        effect.isInteractive = true
        effect.tintColor = tintColor
        return effect
    }

    private static func makeStyleCard(
        style: UIGlassEffect.Style,
        symbolName: String,
        title: String,
        subtitle: String
    ) -> PassthroughVisualEffectView {
        let glassView = PassthroughVisualEffectView(effect: UIGlassEffect(style: style))
        glassView.cornerConfiguration = .corners(radius: .fixed(24))

        let symbolImage = UIImage(
            systemName: symbolName,
            withConfiguration: UIImage.SymbolConfiguration(textStyle: .headline)
        )?.withRenderingMode(.alwaysTemplate)
        let symbolView = UIImageView(image: symbolImage)
        symbolView.tintColor = .label
        symbolView.contentMode = .scaleAspectFit
        symbolView.setContentHuggingPriority(.required, for: .horizontal)
        symbolView.setContentCompressionResistancePriority(.required, for: .horizontal)

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        let headerRow = PassthroughStackView(arrangedSubviews: [symbolView, titleLabel])
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        headerRow.spacing = 6

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .monospacedSystemFont(ofSize: 13, weight: .regular)
        )
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 0

        let stack = PassthroughStackView(arrangedSubviews: [headerRow, subtitleLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 4
        glassView.contentView.addSubview(stack)

        let hugBottomConstraint = stack.bottomAnchor.constraint(
            equalTo: glassView.contentView.bottomAnchor,
            constant: -12
        )
        // Hug content by default while allowing a taller sibling card in the comparison row to expand this card
        hugBottomConstraint.priority = .defaultLow

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: glassView.contentView.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: glassView.contentView.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: glassView.contentView.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: glassView.contentView.bottomAnchor, constant: -12),
            hugBottomConstraint,
        ])

        return glassView
    }
}
