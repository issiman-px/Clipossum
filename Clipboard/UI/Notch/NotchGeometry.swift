import AppKit

/// Describes the camera cutout of a screen and how far the confirmation grows out of it.
struct NotchGeometry: Equatable {
    enum Style {
        /// Wide cutout connected to the top edge.
        case notch
        /// Small free-standing cutout.
        case dynamicIsland
        /// No cutout. The confirmation fades in as a floating pill.
        case none
    }

    let style: Style
    let closedSize: CGSize
    let openSize: CGSize
    /// Distance to the top edge of the screen.
    let topInset: Double

    /// Notches are roughly 180 points wide, a Dynamic Island about a third of that.
    private static let maximumIslandWidth = 120.0
    private static let islandInset = 4.0
    private static let rowHeight = 38.0
    private static let minimumOpenWidth = 330.0

    init(screen: NSScreen) {
        var cutout: CGSize?
        if screen.safeAreaInsets.top > 0,
           let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            cutout = CGSize(
                width: screen.frame.width - left.width - right.width,
                height: screen.safeAreaInsets.top
            )
        }
        self.init(cutout: cutout, menuBarHeight: screen.frame.maxY - screen.visibleFrame.maxY)
    }

    init(cutout: CGSize?, menuBarHeight: Double) {
        let area = cutout ?? CGSize(width: Self.maximumIslandWidth, height: max(menuBarHeight, 28))
        style = switch cutout?.width {
        case nil: .none
        case .some(let width) where width <= Self.maximumIslandWidth: .dynamicIsland
        case .some: .notch
        }

        // A free-standing shape starts slightly inside the reserved area, so it stays hidden.
        topInset = style == .notch ? 0 : Self.islandInset
        closedSize = CGSize(width: area.width - topInset * 2, height: area.height - topInset * 2)
        openSize = CGSize(
            width: max(area.width + 150, Self.minimumOpenWidth),
            height: closedSize.height + Self.rowHeight
        )
    }
}
