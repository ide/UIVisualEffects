import UIKit

/// A `UIVisualEffectView` that lets touches on its empty background pass through to views behind it
/// while keeping interactive controls added to `contentView` tappable.
///
/// Subclassing scopes this behavior to specific effect views instead of globally overriding
/// `hitTest(_:with:)` on every `UIVisualEffectView` in the application.
final class PassthroughVisualEffectView: UIVisualEffectView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hitView = super.hitTest(point, with: event) else {
            return nil
        }
        return (hitView === self || hitView === contentView) ? nil : hitView
    }
}

/// A layout container that forwards touches on empty space to views behind it.
class PassthroughView: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hitView = super.hitTest(point, with: event)
        return hitView === self ? nil : hitView
    }
}

/// A stack view that forwards touches on empty space to views behind it.
final class PassthroughStackView: UIStackView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hitView = super.hitTest(point, with: event)
        return hitView === self ? nil : hitView
    }
}
