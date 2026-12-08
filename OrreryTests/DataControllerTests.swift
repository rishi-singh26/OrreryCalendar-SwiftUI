//
//  DataControllerTests.swift
//  OrreryTests
//
//  Changing the cached date range.
//

import Testing
import Foundation
@testable import Orrery

@MainActor
struct DataControllerTests {
    /// A controller holding a freshly computed default range, backed by an in-memory store.
    private func makeReady() async throws -> DataController {
        let controller = DataController(modelContainer: try ModelContainerFactory.make(inMemory: true))
        await controller.bootstrap()
        try #require(controller.isReady)
        return controller
    }

    /// The day `years` years from today, which is where a range of that size ends.
    private func yearsFromToday(_ years: Int) -> Date {
        UTCDay.calendar.date(byAdding: .year, value: years, to: UTCDay.todayAsUTCMidnight())!
    }

    @Test func rangeChangeIsIgnoredWhileAnotherIsStarting() async throws {
        let controller = try await makeReady()

        // No suspension between the two calls, so the first one's task has not run yet.
        let first = controller.setRange(toYears: 20)
        #expect(controller.isComputing)
        let second = controller.setRange(toYears: 5)
        #expect(second == nil)

        await first?.value
        await second?.value
        #expect(controller.startDate == yearsFromToday(-20))
        #expect(controller.endDate == yearsFromToday(20))
        #expect(!controller.isComputing)
    }
}
