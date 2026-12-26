import SwiftUI

/// Shared measurements and animations, so every view looks like part of one app.
nonisolated enum Design {
    static let panelSize = CGSize(width: 800, height: 500)
    static let panelRadius = 26.0
    static let listWidth = 330.0
    static let rowRadius = 12.0
    static let rowIconSize = 32.0
    static let spacing = 8.0
    static let padding = 16.0

    static let quick = Animation.snappy(duration: 0.18)
    static let island = Animation.spring(response: 0.38, dampingFraction: 0.76)
}
