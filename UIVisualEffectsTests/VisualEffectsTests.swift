import UIKit
import XCTest
@testable import UIVisualEffects

@MainActor
final class VisualEffectsTests: XCTestCase {
    private var hostedWindows: [UIWindow] = []

    override func tearDown() async throws {
        // Detach hosted windows from their scene because XCTest retains test instances and UIKit
        // keeps laying out hidden windows attached to a scene
        for window in hostedWindows {
            window.isHidden = true
            window.rootViewController = nil
            window.windowScene = nil
        }
        hostedWindows.removeAll()
    }

    func testViewLoadsAndLaysOutCleanlyAcrossDeviceSizesAndModes() throws {
        let controller = VisualEffectsViewController()
        let window = try host(controller)
        let screenSize = window.bounds.size

        let layoutSizes: [CGSize] = [
            screenSize,
            CGSize(width: 402, height: 874), // iPhone portrait
            CGSize(width: 874, height: 402), // iPhone landscape
            CGSize(width: 669, height: 951), // iPhone Duo open flat
        ]

        for mode in ShowcaseMode.allCases {
            controller.selectMode(mode)
            XCTAssertEqual(controller.currentMode, mode)
            XCTAssertEqual(controller.modeSegmentedControl.selectedSegmentIndex, mode.rawValue)

            for size in layoutSizes {
                window.frame = CGRect(origin: .zero, size: size)
                window.layoutIfNeeded()
                controller.view.layoutIfNeeded()

                let ambiguousDescriptions = ambiguousViews(in: controller.view)
                XCTAssertTrue(
                    ambiguousDescriptions.isEmpty,
                    "Ambiguous layout detected for mode \(mode) at size \(size): \(ambiguousDescriptions)"
                )
                XCTAssertGreaterThan(controller.photoScrollView.maximumZoomScale, controller.photoScrollView.minimumZoomScale)
                XCTAssertGreaterThan(controller.photoScrollView.zoomScale, 0)

                if let classicShowcase = controller.activeShowcaseView as? ClassicBlurShowcaseView {
                    for (blurView, button) in zip(classicShowcase.blurViews, classicShowcase.iconButtons) {
                        let titleLabel = try XCTUnwrap(firstLabel(in: blurView.contentView))
                        let labelFrame = titleLabel.convert(titleLabel.bounds, to: blurView)
                        let buttonFrame = button.convert(button.bounds, to: blurView)
                        XCTAssertFalse(
                            labelFrame.intersects(buttonFrame),
                            "Classic blur label \(labelFrame) overlaps button \(buttonFrame) at size \(size)"
                        )
                    }
                }
            }
        }
    }

    func testPhotoScrollViewPreservesUserZoomAcrossLayoutChanges() throws {
        let controller = VisualEffectsViewController()
        let window = try host(controller)

        window.frame = CGRect(origin: .zero, size: CGSize(width: 402, height: 874))
        window.layoutIfNeeded()
        let initialPortraitScale = controller.photoScrollView.zoomScale

        // Recompute aspect-fill zoom when resizing before the user interacts with the photo
        window.frame = CGRect(origin: .zero, size: CGSize(width: 874, height: 402))
        window.layoutIfNeeded()
        XCTAssertNotEqual(controller.photoScrollView.zoomScale, initialPortraitScale, accuracy: 0.001)

        // Keep the user's chosen zoom scale across later layout changes once zooming starts
        let customScale = min(controller.photoScrollView.maximumZoomScale, controller.photoScrollView.zoomScale * 1.4)
        controller.scrollViewWillBeginZooming(controller.photoScrollView, with: controller.viewForZooming(in: controller.photoScrollView))
        controller.photoScrollView.zoomScale = customScale

        window.frame = CGRect(origin: .zero, size: CGSize(width: 669, height: 951))
        window.layoutIfNeeded()
        XCTAssertEqual(controller.photoScrollView.zoomScale, customScale, accuracy: 0.001)
    }

    func testSwitchingModesBuildsExpectedVisualEffectHierarchies() throws {
        let controller = VisualEffectsViewController()
        controller.loadViewIfNeeded()

        controller.selectMode(.glass)
        let glassShowcase = try XCTUnwrap(controller.activeShowcaseView as? GlassShowcaseView)
        XCTAssertTrue(glassShowcase.regularGlassView.effect is UIGlassEffect)
        XCTAssertTrue(glassShowcase.clearGlassView.effect is UIGlassEffect)

        let interactiveEffect = try XCTUnwrap(glassShowcase.interactiveGlassView.effect as? UIGlassEffect)
        XCTAssertTrue(interactiveEffect.isInteractive)
        XCTAssertNotNil(interactiveEffect.tintColor)

        glassShowcase.selectTint(at: 3, animated: false)
        let untintedEffect = try XCTUnwrap(glassShowcase.interactiveGlassView.effect as? UIGlassEffect)
        XCTAssertNil(untintedEffect.tintColor)
        XCTAssertTrue(untintedEffect.isInteractive)

        let containerEffect = try XCTUnwrap(glassShowcase.glassContainerView.effect as? UIGlassContainerEffect)
        XCTAssertGreaterThan(containerEffect.spacing, 0)
        XCTAssertEqual(glassShowcase.containerGlassItemViews.count, 4)
        for itemView in glassShowcase.containerGlassItemViews {
            XCTAssertTrue(itemView.isDescendant(of: glassShowcase.glassContainerView.contentView))
            XCTAssertTrue(itemView.effect is UIGlassEffect)
        }

        XCTAssertTrue(glassShowcase.isContainerMerged)
        glassShowcase.toggleContainerMerge(animated: false)
        XCTAssertFalse(glassShowcase.isContainerMerged)

        controller.selectMode(.materials)
        let materialsShowcase = try XCTUnwrap(controller.activeShowcaseView as? MaterialsShowcaseView)
        XCTAssertEqual(materialsShowcase.materialBlurViews.count, 4)
        for blurView in materialsShowcase.materialBlurViews {
            XCTAssertTrue(blurView.effect is UIBlurEffect)
            let vibrancyViews = blurView.contentView.subviews.compactMap { $0 as? UIVisualEffectView }
                .filter { $0.effect is UIVibrancyEffect }
            XCTAssertEqual(vibrancyViews.count, 4)
        }

        controller.selectMode(.classicBlur)
        let classicShowcase = try XCTUnwrap(controller.activeShowcaseView as? ClassicBlurShowcaseView)
        XCTAssertEqual(classicShowcase.blurViews.count, 3)
        XCTAssertEqual(classicShowcase.iconButtons.count, 3)
        for (blurView, button) in zip(classicShowcase.blurViews, classicShowcase.iconButtons) {
            XCTAssertTrue(blurView.effect is UIBlurEffect)
            let vibrancyView = try XCTUnwrap(
                blurView.contentView.subviews.first { ($0 as? UIVisualEffectView)?.effect is UIVibrancyEffect }
                    as? UIVisualEffectView
            )
            XCTAssertTrue(button.isDescendant(of: vibrancyView.contentView))
            XCTAssertEqual(button.image(for: .normal)?.renderingMode, .alwaysTemplate)
        }
    }

    func testPassthroughVisualEffectViewForwardsEmptyTouchesAndPreservesButtons() {
        let hostView = UIView(frame: CGRect(x: 0, y: 0, width: 240, height: 240))
        let effectView = PassthroughVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
        effectView.frame = hostView.bounds
        hostView.addSubview(effectView)

        let stack = PassthroughStackView(frame: effectView.contentView.bounds)
        effectView.contentView.addSubview(stack)

        let container = PassthroughView(frame: CGRect(x: 0, y: 0, width: 240, height: 240))
        stack.addArrangedSubview(container)

        let button = UIButton(type: .system)
        button.frame = CGRect(x: 80, y: 80, width: 80, height: 80)
        container.addSubview(button)

        hostView.layoutIfNeeded()

        let emptyPoint = CGPoint(x: 10, y: 10)
        XCTAssertNil(effectView.hitTest(emptyPoint, with: nil))
        XCTAssertIdentical(hostView.hitTest(emptyPoint, with: nil), hostView)

        let buttonPoint = CGPoint(x: 120, y: 120)
        XCTAssertIdentical(effectView.hitTest(buttonPoint, with: nil), button)
        XCTAssertIdentical(hostView.hitTest(buttonPoint, with: nil), button)
    }

    func testAppearanceToggleCyclesSystemLightAndDarkStyles() {
        let controller = VisualEffectsViewController()
        controller.loadViewIfNeeded()

        XCTAssertEqual(controller.appearanceMode, .system)
        XCTAssertEqual(controller.overrideUserInterfaceStyle, .unspecified)
        XCTAssertEqual(controller.appearanceButton.accessibilityValue, "System")

        controller.cycleAppearance()
        XCTAssertEqual(controller.appearanceMode, .light)
        XCTAssertEqual(controller.overrideUserInterfaceStyle, .light)
        XCTAssertEqual(controller.appearanceButton.accessibilityValue, "Light")

        controller.cycleAppearance()
        XCTAssertEqual(controller.appearanceMode, .dark)
        XCTAssertEqual(controller.overrideUserInterfaceStyle, .dark)
        XCTAssertEqual(controller.appearanceButton.accessibilityValue, "Dark")

        controller.cycleAppearance()
        XCTAssertEqual(controller.appearanceMode, .system)
        XCTAssertEqual(controller.overrideUserInterfaceStyle, .unspecified)
        XCTAssertEqual(controller.appearanceButton.accessibilityValue, "System")
    }

    private func host(_ viewController: UIViewController) throws -> UIWindow {
        let activeScene = try XCTUnwrap(
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first
        )
        let window = UIWindow(windowScene: activeScene)
        window.rootViewController = viewController
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        hostedWindows.append(window)
        return window
    }

    private func ambiguousViews(in rootView: UIView, path: String = "root") -> [String] {
        var results: [String] = []
        if rootView.hasAmbiguousLayout {
            results.append("\(path) (\(type(of: rootView)), frame=\(rootView.frame))")
        }
        for (index, subview) in rootView.subviews.enumerated() {
            results.append(contentsOf: ambiguousViews(in: subview, path: "\(path)/\(type(of: subview))[\(index)]"))
        }
        return results
    }

    private func firstLabel(in rootView: UIView) -> UILabel? {
        if let label = rootView as? UILabel {
            return label
        }
        for subview in rootView.subviews {
            if let found = firstLabel(in: subview) {
                return found
            }
        }
        return nil
    }
}
