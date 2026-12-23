import Testing
@testable import TrainingCore

struct ScrollDirectionTests {
    private func collapsed(after positions: [Double], maximum: Double = 500) -> Bool {
        var direction = ScrollDirection(distance: 24)
        for position in positions { direction.update(position: position, maximum: maximum) }
        return direction.isCollapsed
    }

    @Test func followsClearMovement() {
        #expect(!collapsed(after: [0, 10, 20]))
        #expect(collapsed(after: [0, 10, 30]))
        #expect(collapsed(after: [0, 200, 190]), "A small movement back changes nothing")
        #expect(!collapsed(after: [0, 200, 170]))
        #expect(!collapsed(after: [0, 200, 0]))
    }

    @Test func bouncingAtTheEndsIsNotScrolling() {
        #expect(collapsed(after: [0, 100, 180, 100], maximum: 100))
        #expect(!collapsed(after: [0, -60, 0]))
        #expect(!collapsed(after: [0, 60, 0], maximum: 0), "A list that fits never collapses")
    }

    @Test func continuesFromAnExternalChange() {
        var direction = ScrollDirection(distance: 24)
        direction.update(position: 200, maximum: 500)
        direction.reset(isCollapsed: false, at: 200)
        direction.update(position: 210, maximum: 500)
        #expect(!direction.isCollapsed)
        direction.update(position: 230, maximum: 500)
        #expect(direction.isCollapsed)
    }
}
