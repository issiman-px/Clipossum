import SwiftUI

/// Confirmation that grows out of the camera cutout. Pure black, so OLED pixels simply stay off.
struct NotchView: View {
    let model: NotchModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let geometry = model.geometry, let message = model.message {
            let isLarge = model.isOpen || reduceMotion
            let size = isLarge ? geometry.openSize : geometry.closedSize

            NotchContent(message: message, topHeight: geometry.closedSize.height)
                .frame(width: geometry.openSize.width, height: geometry.openSize.height)
                .opacity(model.isOpen ? 1 : 0)
                .blur(radius: isLarge ? 0 : 6)
                .frame(width: size.width, height: size.height, alignment: .top)
                .background(.black)
                .clipShape(shape(for: geometry, isLarge: isLarge))
                .opacity(isVisible(geometry) ? 1 : 0)
                .padding(.top, geometry.topInset)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .environment(\.colorScheme, .dark)
                .accessibilityHidden(true)
        }
    }

    private func shape(for geometry: NotchGeometry, isLarge: Bool) -> NotchShape {
        if geometry.style == .notch {
            NotchShape(isAttached: true, flare: isLarge ? 10 : 5, radius: isLarge ? 22 : 9)
        } else {
            NotchShape(isAttached: false, flare: 0, radius: isLarge ? 28 : geometry.closedSize.height / 2)
        }
    }

    /// Without a cutout, or without motion, the shape has to fade instead of merging.
    private func isVisible(_ geometry: NotchGeometry) -> Bool {
        model.isOpen || (geometry.style != .none && reduceMotion == false)
    }
}
