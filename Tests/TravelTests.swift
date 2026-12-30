import Foundation
import SwiftData
import Testing
@testable import Habit_Formed

/// Days stay the days they were, wherever the phone is.
@MainActor @Suite(.serialized) struct TravelTests {
    private let home = TimeZone(identifier: "America/New_York")!

    private func inZone(_ name: String, _ body: () throws -> Void) rethrows {
        let before = NSTimeZone.default
        NSTimeZone.default = TimeZone(identifier: name)!
        defer { NSTimeZone.default = before }
        try body()
    }

    @Test(arguments: ["America/Los_Angeles", "Europe/London", "Asia/Tokyo", "Pacific/Auckland", "Pacific/Honolulu"])
    func aDayIsTheSameDayAnywhere(_ name: String) {
        let there = TimeZone(identifier: name)!
        let may = DayKey.key(DayKey.date(20_270_531, in: home), in: home)
        #expect(may == 20_270_531)
        #expect(DayKey.key(DayKey.date(may, in: there), in: there) == may)
        #expect(DayKey.date(may, in: there) != DayKey.date(may, in: home))
    }

    @Test func severalADayByHandOnceByHealth() throws {
        let container = try ModelContainer(for: Goal.self, Leg.self, Step.self, Reading.self, configurations: .init(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let goal = Goal(title: "Read", name: "Books", startsOn: .now, summitOn: .now.addingTimeInterval(86_400 * 300))
        context.insert(goal)
        let leg = Leg(.init(title: "Finish a book", times: 15, perWeek: 1, gate: 15, adds: 1, everyDays: 20), order: 0)
        context.insert(leg)
        leg.goal = goal
        #expect(leg.value.everyDays == 20)
        #expect(goal.check(leg.id))
        #expect(goal.check(leg.id, at: .now.addingTimeInterval(1), adds: 3))
        #expect(!goal.check(leg.id, fromHealth: true))
        #expect(goal.climb.steps.map(\.adds) == [1, 3])
        goal.uncheck(leg.id)
        #expect(goal.climb.steps.map(\.adds) == [1])
    }

    @Test func aStepTakenAtHomeCanBeTakenBackAway() throws {
        let container = try ModelContainer(for: Goal.self, Leg.self, Step.self, Reading.self, configurations: .init(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let noon = ISO8601DateFormatter().date(from: "2027-03-10T17:00:00Z")!
        var goal: Goal!
        var legID: UUID!
        inZone("America/New_York") {
            goal = Goal(title: "Run", name: "Run", startsOn: noon, summitOn: ISO8601DateFormatter().date(from: "2027-05-31T16:00:00Z")!)
            context.insert(goal)
            let leg = Leg(.init(title: "Run 2 miles", times: 9, perWeek: 3), order: 0)
            context.insert(leg)
            leg.goal = goal
            legID = leg.id
            #expect(goal.check(legID, on: noon, at: noon))
        }
        for place in ["America/Los_Angeles", "Europe/London"] {
            inZone(place) {
                #expect(Calendar.current.dateComponents([.month, .day], from: goal.climb.summitOn) == DateComponents(month: 5, day: 31))
                if case .done = goal.climb.day(noon) {} else { Issue.record("Not done in \(place)") }
                // Health does not log it twice.
                #expect(!goal.check(legID, on: noon, at: noon, fromHealth: true))
            }
        }
        inZone("Europe/London") {
            goal.uncheck(legID, on: noon)
            #expect(goal.climb.steps.isEmpty)
        }
    }
}
