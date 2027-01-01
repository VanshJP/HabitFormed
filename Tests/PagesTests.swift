import Foundation
import Testing
@testable import Habit_Formed

/// A swipe ends on Today or on the goals, and never between them.
@Suite struct PagesTests {
    /// Where a swipe rests, with Today as tall as the screen or taller.
    private func rest(_ y: CGFloat, from start: CGFloat, speed: CGFloat = 0, today: CGFloat = 670) -> CGFloat {
        TwoPages.rest(y, from: start, speed: speed, edge: today, viewport: 670)
    }

    @Test func aSwipeUpIsTheGoals() {
        #expect(rest(300, from: 0, speed: 1) == 670 && rest(2_000, from: 0, speed: 3) == 670, "a hard one goes no further than their top")
        #expect(rest(130, from: 0) == 670 && rest(60, from: 0) == 0, "a slow one when it is more than a touch")
    }

    @Test func aSwipeDownFromTheirTopIsToday() {
        #expect(rest(400, from: 670, speed: -1) == 0 && rest(600, from: 670) == 670)
        #expect(rest(540, from: 670) == 0 && rest(620, from: 670) == 670, "so does a slow one, when it is meant")
        #expect(rest(560, from: 690, speed: -0.4) == 0, "a page a little way down is still at its top")
    }

    @Test func theGoalsScrollByThemselves() {
        #expect(rest(1_100, from: 670, speed: 2) == 1_100 && rest(900, from: 1_300, speed: -1) == 900)
        #expect(rest(100, from: 1_300, speed: -4) == 670, "thrown back up, it stops at their top")
    }

    /// More habits than fit, and the last of them is seen before the goals.
    @Test func aLongDayIsScrolledToItsEnd() {
        #expect(rest(150, from: 0, speed: 1, today: 1_000) == 150)
        #expect(rest(900, from: 0, speed: 3, today: 1_000) == 330)
        #expect(rest(500, from: 330, speed: 1, today: 1_000) == 1_000)
        #expect(rest(700, from: 1_000, speed: -1, today: 1_000) == 330)
    }

    @Test func beforeItIsMeasured() { #expect(TwoPages.rest(40, from: 0, speed: 1, edge: 0, viewport: 0) == 40) }
}
