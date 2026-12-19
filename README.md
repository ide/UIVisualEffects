# UIVisualEffects

Explore `UIVisualEffectView` in UIKit on iOS 27 using Swift 6. The sample overlays Liquid Glass, adaptive system materials, and classic blur and vibrancy panes on top of an interactive, zoomable photograph of El Capitan so you can pan clouds, granite cliffs, and dark forest behind every effect in real time.

<img src="Screenshots/UIVisualEffects.png" width="375" alt="UIVisualEffects running on iOS 27">

## Requirements

- Xcode 27 or later
- iOS 27.0 or later
- Swift 6

Open `UIVisualEffects.xcodeproj` and run the `UIVisualEffects` scheme on a simulator or device.

## What the App Demonstrates

### Liquid Glass (`UIGlassEffect` and `UIGlassContainerEffect`)

`GlassShowcaseView` compares `UIGlassEffect(style: .regular)` and `UIGlassEffect(style: .clear)` side by side, configures an interactive tinted card (`isInteractive = true` and `tintColor`), and nests individual `UIGlassEffect` views inside a `UIGlassContainerEffect` view's `contentView`. Setting `spacing` on `UIGlassContainerEffect` controls the distance at which adjacent glass shapes render as a single merged surface; toggling between close and wide spacing animates that merge live.

### System Materials (`UIBlurEffect` and `UIVibrancyEffect.Style`)

`MaterialsShowcaseView` stacks adaptive system materials (`.systemUltraThinMaterial`, `.systemThinMaterial`, `.systemMaterial`, and `.systemThickMaterial`) and pairs each one with nested vibrancy views created from the same `UIBlurEffect`:

- `UIVibrancyEffect(blurEffect:style:)` with `.label` and `.secondaryLabel` for text hierarchy
- `.fill` for translucent capsule badges behind vibrant template symbols
- `.separator` for hairline dividers along each band

Use the appearance button in the top bar to switch between System, Light, and Dark interface styles and watch both the materials and vibrancy layers adapt.

### Classic Blur and Vibrancy

`ClassicBlurShowcaseView` pairs `.extraLight`, `.light`, and `.dark` `UIBlurEffect` bands with `UIVibrancyEffect(blurEffect:)`. Always add subviews to a visual effect view's `contentView`, pair `UIVibrancyEffect` with the same `UIBlurEffect` used by its parent blur view, and configure icons with `.withRenderingMode(.alwaysTemplate)` so vibrancy composites their alpha mask.

### Touch Passthrough (`PassthroughVisualEffectView`)

Because `UIVisualEffectView` intercepts touches by default, `PassthroughVisualEffectView` overrides `hitTest(_:with:)` to return `nil` when a touch lands on `self` or `contentView`. Subclassing scopes passthrough behavior to specific effect views without altering unrelated `UIVisualEffectView` instances, letting pan and pinch gestures reach the underlying `UIScrollView` while buttons inside `contentView` remain tappable.

## Historical Note

In early iOS 8 betas you could [cancel the vibrancy effect](CancelingVibrancy.md) so that subviews appeared blurred on top of a vibrant background. Apple removed that undocumented behavior before iOS 8 shipped.
