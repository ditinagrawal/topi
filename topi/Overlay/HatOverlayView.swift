import SwiftUI

nonisolated enum HatMotion {
    /// A hat pops onto the pointer with a slight overshoot.
    static let pop = Animation.spring(response: 0.3, dampingFraction: 0.55)
    /// And leaves a little faster than it arrived.
    static let leave = Animation.easeIn(duration: 0.14)
    /// Used when the hat moves to suit a different pointer shape or size.
    static let settle = Animation.spring(response: 0.28, dampingFraction: 0.8)
    static let bounce = Animation.spring(response: 0.2, dampingFraction: 0.55)
}

extension AnyTransition {
    /// Hats grow from, and shrink back into, the spot where they rest.
    static var hat: AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 0.4, anchor: .bottom).combined(with: .opacity).animation(HatMotion.pop),
            removal: .scale(scale: 0.4, anchor: .bottom).combined(with: .opacity).animation(HatMotion.leave)
        )
    }
}

/// The panel's content. It re-renders when the hat, its size or the pointer
/// shape changes, and never while the pointer just moves.
struct HatOverlayView: View {
    let resolver: HatResolver
    let settings: TopiSettings
    let pointerShape: PointerShapeDetector

    var body: some View {
        let hat = resolver.hat
        ZStack(alignment: .bottom) {
            if let hat {
                HatView(hat: hat)
                    .transition(.hat)
                    .id(hat)
            }
        }
        .phaseAnimator([1.0, 1.22, 1.0], trigger: resolver.pulse) { view, scale in
            view.scaleEffect(scale, anchor: .bottom)
        } animation: { _ in
            HatMotion.bounce
        }
        .perched(size: settings.hatSize.points, placement: pointerShape.placement)
        .animation(HatMotion.settle, value: hat)
        .animation(HatMotion.settle, value: pointerShape.placement)
        .animation(HatMotion.settle, value: settings.hatSize)
        .accessibilityHidden(true)
    }
}
