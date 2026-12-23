import SwiftUI

/// Outline of the confirmation: a pill for the Dynamic Island, or a shape that flares out
/// at the top edge for a notch.
@Animatable
nonisolated struct NotchShape: Shape {
    @AnimatableIgnored var isAttached: Bool
    var flare: Double
    var radius: Double

    func path(in rect: CGRect) -> Path {
        isAttached ? attachedPath(in: rect) : Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
    }

    private func attachedPath(in rect: CGRect) -> Path {
        let left = rect.minX + flare
        let right = rect.maxX - flare

        return Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addArc(
                tangent1End: CGPoint(x: right, y: rect.minY),
                tangent2End: CGPoint(x: right, y: rect.maxY),
                radius: flare
            )
            path.addArc(
                tangent1End: CGPoint(x: right, y: rect.maxY),
                tangent2End: CGPoint(x: left, y: rect.maxY),
                radius: radius
            )
            path.addArc(
                tangent1End: CGPoint(x: left, y: rect.maxY),
                tangent2End: CGPoint(x: left, y: rect.minY),
                radius: radius
            )
            path.addArc(
                tangent1End: CGPoint(x: left, y: rect.minY),
                tangent2End: CGPoint(x: rect.minX, y: rect.minY),
                radius: flare
            )
            path.closeSubpath()
        }
    }
}
