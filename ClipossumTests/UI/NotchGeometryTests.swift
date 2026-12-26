import Foundation
import Testing
@testable import Clipossum

struct NotchGeometryTests {
    @Test func narrowCutoutIsDynamicIsland() {
        let geometry = NotchGeometry(cutout: CGSize(width: 59, height: 40), menuBarHeight: 40)
        #expect(geometry.style == .dynamicIsland)
        #expect(geometry.closedSize == CGSize(width: 51, height: 32))
        #expect(geometry.openSize.width == 330)
    }

    @Test func wideCutoutIsNotchAtTopEdge() {
        let geometry = NotchGeometry(cutout: CGSize(width: 185, height: 32), menuBarHeight: 32)
        #expect(geometry.style == .notch)
        #expect(geometry.topInset == 0)
        #expect(geometry.closedSize == CGSize(width: 185, height: 32))
    }

    @Test func screenWithoutCutoutUsesPill() {
        #expect(NotchGeometry(cutout: nil, menuBarHeight: 0).style == .none)
    }
}
