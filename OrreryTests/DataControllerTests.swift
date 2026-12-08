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

    /// Checks that the cache spans exactly `start...end`, and that every day in it matches
    /// a fresh computation of that range, so a splice at the wrong offset can't pass.
    private func expectCache(of controller: DataController, from start: Date, through end: Date) throws {
        #expect(controller.lastErrorMessage == nil)
        #expect(controller.startDate == start)
        #expect(controller.endDate == end)
        let dayCount = try UTCDay.dayCount(from: start, to: end) + 1
        #expect(controller.dayCount == dayCount)
        
        let expected = try PlanetEngineClient.computePackedData(fromUTCDay: start, throughUTCDay: end)
        let mismatched = (0..<dayCount).filter { day in
            let date = UTCDay.calendar.date(byAdding: .day, value: day, to: start)!
            guard let snapshot = controller.snapshot(for: date), snapshot.date == date else { return true }
            var values = snapshot.planets.flatMap {
                [$0.distanceAU * PlanetEngineClient.distanceScale, $0.angleDeg * PlanetEngineClient.angleScale]
            }
            values.append(snapshot.moonPhaseDeg * PlanetEngineClient.moonPhaseScale)
            let base = day * PlanetEngineClient.bytesPerDay
            return values.count * 2 != PlanetEngineClient.bytesPerDay || values.enumerated().contains { index, value in
                expected.readUInt16LE(at: base + index * 2) != UInt16(value.rounded())
            }
        }
        #expect(mismatched.isEmpty, "\(mismatched.count) of \(dayCount) days differ, first at offset \(mismatched.first ?? -1)")
    }
    
    @Test func setRangeGrowsBothEnds() async throws {
        let controller = try await makeReady()
        await controller.setRange(toYears: 12)?.value
        try expectCache(of: controller, from: yearsFromToday(-12), through: yearsFromToday(12))
    }
    
    @Test func setRangeShrinksBothEnds() async throws {
        let controller = try await makeReady()
        await controller.setRange(toYears: 2)?.value
        try expectCache(of: controller, from: yearsFromToday(-2), through: yearsFromToday(2))
    }
    
    @Test func setRangeRegrowsAfterShrinking() async throws {
        let controller = try await makeReady()
        await controller.setRange(toYears: 1)?.value
        await controller.setRange(toYears: 3)?.value
        try expectCache(of: controller, from: yearsFromToday(-3), through: yearsFromToday(3))
    }
    
    @Test func extendRangeGrowsButNeverShrinks() async throws {
        let controller = try await makeReady()
        #expect(controller.extendRange(toYears: 2) == nil)
        await controller.extendRange(toYears: 12)?.value
        try expectCache(of: controller, from: yearsFromToday(-12), through: yearsFromToday(12))
    }
    
    @Test func changedRangeIsWhatTheNextLaunchLoads() async throws {
        let container = try ModelContainerFactory.make(inMemory: true)
        let first = DataController(modelContainer: container)
        await first.bootstrap()
        await first.setRange(toYears: 2)?.value
        
        let relaunched = DataController(modelContainer: container)
        await relaunched.bootstrap()
        try expectCache(of: relaunched, from: yearsFromToday(-2), through: yearsFromToday(2))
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
