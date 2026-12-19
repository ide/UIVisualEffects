import UIKit

enum ShowcaseMode: Int, CaseIterable {
    case glass
    case materials
    case classicBlur

    var title: String {
        switch self {
        case .glass: "Glass"
        case .materials: "Materials"
        case .classicBlur: "Classic"
        }
    }
}

enum AppearanceMode: Int, CaseIterable {
    case system
    case light
    case dark

    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    var symbolName: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }

    var accessibilityValue: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var next: AppearanceMode {
        let all = Self.allCases
        return all[(rawValue + 1) % all.count]
    }
}

final class VisualEffectsViewController: UIViewController {
    let photoScrollView = UIScrollView()
    let modeSegmentedControl = UISegmentedControl(items: ShowcaseMode.allCases.map(\.title))
    let appearanceButton = UIButton(type: .system)

    private(set) var currentMode: ShowcaseMode = .glass
    private(set) var appearanceMode: AppearanceMode = .system
    private(set) var activeShowcaseView: UIView?

    private let photoImageView = UIImageView()
    private let headerContainerView: PassthroughVisualEffectView
    private let showcaseHostView = PassthroughView()

    private var hasUserInteractedWithPhoto = false
    private var lastPhotoLayoutSize: CGSize = .zero

    init() {
        let containerEffect = UIGlassContainerEffect()
        containerEffect.spacing = 12
        headerContainerView = PassthroughVisualEffectView(effect: containerEffect)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        configurePhotoScrollView()
        configureHeaderControls()
        configureShowcaseHost()
        selectMode(.glass)
        applyAppearance(.system)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updatePhotoLayoutIfNeeded()
    }

    func selectMode(_ mode: ShowcaseMode) {
        currentMode = mode
        modeSegmentedControl.selectedSegmentIndex = mode.rawValue

        activeShowcaseView?.removeFromSuperview()

        let showcaseView: UIView = switch mode {
        case .glass:
            GlassShowcaseView()
        case .materials:
            MaterialsShowcaseView()
        case .classicBlur:
            ClassicBlurShowcaseView()
        }

        showcaseView.translatesAutoresizingMaskIntoConstraints = false
        showcaseHostView.addSubview(showcaseView)

        NSLayoutConstraint.activate([
            showcaseView.topAnchor.constraint(equalTo: showcaseHostView.topAnchor),
            showcaseView.leadingAnchor.constraint(equalTo: showcaseHostView.leadingAnchor),
            showcaseView.trailingAnchor.constraint(equalTo: showcaseHostView.trailingAnchor),
            showcaseView.bottomAnchor.constraint(equalTo: showcaseHostView.bottomAnchor),
        ])

        activeShowcaseView = showcaseView
    }

    func cycleAppearance() {
        applyAppearance(appearanceMode.next)
    }

    func applyAppearance(_ mode: AppearanceMode) {
        appearanceMode = mode
        overrideUserInterfaceStyle = mode.userInterfaceStyle

        let image = UIImage(
            systemName: mode.symbolName,
            withConfiguration: UIImage.SymbolConfiguration(textStyle: .body)
        )?.withRenderingMode(.alwaysTemplate)
        appearanceButton.setImage(image, for: .normal)
        appearanceButton.accessibilityValue = mode.accessibilityValue
    }

    private func configurePhotoScrollView() {
        photoScrollView.translatesAutoresizingMaskIntoConstraints = false
        photoScrollView.delegate = self
        photoScrollView.backgroundColor = .black
        photoScrollView.contentInsetAdjustmentBehavior = .never
        photoScrollView.showsHorizontalScrollIndicator = false
        photoScrollView.showsVerticalScrollIndicator = false
        photoScrollView.bouncesZoom = true
        view.addSubview(photoScrollView)

        let elCapitanImage = UIImage(named: "ElCapitan")
        photoImageView.image = elCapitanImage
        if let size = elCapitanImage?.size {
            photoImageView.frame = CGRect(origin: .zero, size: size)
            photoScrollView.contentSize = size
        }
        photoScrollView.addSubview(photoImageView)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handlePhotoDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        photoScrollView.addGestureRecognizer(doubleTap)

        NSLayoutConstraint.activate([
            photoScrollView.topAnchor.constraint(equalTo: view.topAnchor),
            photoScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            photoScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            photoScrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func configureHeaderControls() {
        headerContainerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerContainerView)

        let modeGlassView = UIVisualEffectView(effect: UIGlassEffect(style: .regular))
        modeGlassView.translatesAutoresizingMaskIntoConstraints = false
        modeGlassView.cornerConfiguration = .capsule()

        modeSegmentedControl.translatesAutoresizingMaskIntoConstraints = false
        modeSegmentedControl.addAction(UIAction { [weak self] _ in
            guard let self, let mode = ShowcaseMode(rawValue: self.modeSegmentedControl.selectedSegmentIndex) else {
                return
            }
            self.selectMode(mode)
        }, for: .valueChanged)
        modeGlassView.contentView.addSubview(modeSegmentedControl)

        let appearanceEffect = UIGlassEffect(style: .regular)
        appearanceEffect.isInteractive = true
        let appearanceGlassView = UIVisualEffectView(effect: appearanceEffect)
        appearanceGlassView.translatesAutoresizingMaskIntoConstraints = false
        appearanceGlassView.cornerConfiguration = .capsule()

        appearanceButton.translatesAutoresizingMaskIntoConstraints = false
        appearanceButton.tintColor = .label
        appearanceButton.accessibilityLabel = "Appearance"
        appearanceButton.addAction(UIAction { [weak self] _ in
            self?.cycleAppearance()
        }, for: .touchUpInside)
        appearanceGlassView.contentView.addSubview(appearanceButton)

        let headerStack = PassthroughStackView(arrangedSubviews: [modeGlassView, appearanceGlassView])
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 10
        headerContainerView.contentView.addSubview(headerStack)

        let preferredWidth = headerContainerView.widthAnchor.constraint(
            equalTo: view.safeAreaLayoutGuide.widthAnchor,
            constant: -32
        )
        preferredWidth.priority = .defaultHigh

        NSLayoutConstraint.activate([
            headerContainerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            headerContainerView.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
            headerContainerView.leadingAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            headerContainerView.trailingAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            headerContainerView.widthAnchor.constraint(lessThanOrEqualToConstant: 520),
            preferredWidth,

            headerStack.topAnchor.constraint(equalTo: headerContainerView.contentView.topAnchor),
            headerStack.leadingAnchor.constraint(equalTo: headerContainerView.contentView.leadingAnchor),
            headerStack.trailingAnchor.constraint(equalTo: headerContainerView.contentView.trailingAnchor),
            headerStack.bottomAnchor.constraint(equalTo: headerContainerView.contentView.bottomAnchor),

            modeSegmentedControl.topAnchor.constraint(equalTo: modeGlassView.contentView.topAnchor, constant: 4),
            modeSegmentedControl.leadingAnchor.constraint(equalTo: modeGlassView.contentView.leadingAnchor, constant: 4),
            modeSegmentedControl.trailingAnchor.constraint(equalTo: modeGlassView.contentView.trailingAnchor, constant: -4),
            modeSegmentedControl.bottomAnchor.constraint(equalTo: modeGlassView.contentView.bottomAnchor, constant: -4),

            appearanceGlassView.widthAnchor.constraint(equalToConstant: 44),
            appearanceGlassView.heightAnchor.constraint(equalToConstant: 44),
            appearanceButton.topAnchor.constraint(equalTo: appearanceGlassView.contentView.topAnchor),
            appearanceButton.leadingAnchor.constraint(equalTo: appearanceGlassView.contentView.leadingAnchor),
            appearanceButton.trailingAnchor.constraint(equalTo: appearanceGlassView.contentView.trailingAnchor),
            appearanceButton.bottomAnchor.constraint(equalTo: appearanceGlassView.contentView.bottomAnchor),
        ])
    }

    private func configureShowcaseHost() {
        showcaseHostView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(showcaseHostView)

        // Keep an open band of raw El Capitan sky visible above the showcase when vertical space allows
        let skyWindowGuide = UILayoutGuide()
        view.addLayoutGuide(skyWindowGuide)

        let preferredSkyHeight = skyWindowGuide.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.24)
        // Lower the sky window's height priority below label compression resistance (750) so compact
        // heights and large text sizes never clip
        preferredSkyHeight.priority = UILayoutPriority(500)

        NSLayoutConstraint.activate([
            skyWindowGuide.topAnchor.constraint(equalTo: view.topAnchor),
            preferredSkyHeight,

            showcaseHostView.topAnchor.constraint(greaterThanOrEqualTo: headerContainerView.bottomAnchor, constant: 12),
            showcaseHostView.topAnchor.constraint(equalTo: skyWindowGuide.bottomAnchor),
            showcaseHostView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            showcaseHostView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            showcaseHostView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func updatePhotoLayoutIfNeeded() {
        let boundsSize = photoScrollView.bounds.size
        guard boundsSize.width > 0, boundsSize.height > 0, boundsSize != lastPhotoLayoutSize else {
            return
        }
        guard let imageSize = photoImageView.image?.size, imageSize.width > 0, imageSize.height > 0 else {
            return
        }

        lastPhotoLayoutSize = boundsSize

        let horizontalScale = boundsSize.width / imageSize.width
        let verticalScale = boundsSize.height / imageSize.height
        let aspectFitScale = min(horizontalScale, verticalScale)
        let aspectFillScale = max(horizontalScale, verticalScale)

        photoScrollView.minimumZoomScale = aspectFitScale
        photoScrollView.maximumZoomScale = max(2.0, aspectFillScale * 2.5)

        if !hasUserInteractedWithPhoto {
            photoScrollView.zoomScale = aspectFillScale
            // Offset slightly toward El Capitan's sunlit granite face while keeping sky and valley in frame
            let maxOffsetX = max(0, photoScrollView.contentSize.width - boundsSize.width)
            let maxOffsetY = max(0, photoScrollView.contentSize.height - boundsSize.height)
            photoScrollView.contentOffset = CGPoint(x: maxOffsetX * 0.36, y: maxOffsetY * 0.5)
        } else {
            let clampedScale = min(max(photoScrollView.zoomScale, aspectFitScale), photoScrollView.maximumZoomScale)
            if clampedScale != photoScrollView.zoomScale {
                photoScrollView.zoomScale = clampedScale
            }
        }

        updatePhotoContentInset()
    }

    private func updatePhotoContentInset() {
        let horizontalInset = max(0, (photoScrollView.bounds.width - photoScrollView.contentSize.width) / 2)
        let verticalInset = max(0, (photoScrollView.bounds.height - photoScrollView.contentSize.height) / 2)
        photoScrollView.contentInset = UIEdgeInsets(
            top: verticalInset,
            left: horizontalInset,
            bottom: verticalInset,
            right: horizontalInset
        )
    }

    @objc private func handlePhotoDoubleTap(_ recognizer: UITapGestureRecognizer) {
        guard let imageSize = photoImageView.image?.size, imageSize.width > 0, imageSize.height > 0 else {
            return
        }
        hasUserInteractedWithPhoto = true
        let boundsSize = photoScrollView.bounds.size
        let aspectFillScale = max(boundsSize.width / imageSize.width, boundsSize.height / imageSize.height)

        if abs(photoScrollView.zoomScale - aspectFillScale) < 0.05 {
            let targetScale = min(photoScrollView.maximumZoomScale, aspectFillScale * 1.8)
            let tapPoint = recognizer.location(in: photoImageView)
            let zoomWidth = boundsSize.width / targetScale
            let zoomHeight = boundsSize.height / targetScale
            let zoomRect = CGRect(
                x: tapPoint.x - zoomWidth / 2,
                y: tapPoint.y - zoomHeight / 2,
                width: zoomWidth,
                height: zoomHeight
            )
            photoScrollView.zoom(to: zoomRect, animated: true)
        } else {
            photoScrollView.setZoomScale(aspectFillScale, animated: true)
        }
    }
}

extension VisualEffectsViewController: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        photoImageView
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        hasUserInteractedWithPhoto = true
    }

    func scrollViewWillBeginZooming(_ scrollView: UIScrollView, with view: UIView?) {
        hasUserInteractedWithPhoto = true
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        updatePhotoContentInset()
    }
}
