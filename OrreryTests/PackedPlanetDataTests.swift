//
//  PackedPlanetDataTests.swift
//  OrreryTests
//

import Testing
import Foundation
@testable import Orrery

struct PackedPlanetDataTests {
    private func day(_ day: Int) -> Date {
        utcDate(year: 2026, month: 3, day: day)
    }
    
    private func computed(_ first: Int, _ last: Int) throws -> Data {
        try PlanetEngineClient.computePackedData(fromUTCDay: day(first), throughUTCDay: day(last))
    }
    
    /// A cached blob covering 10...20 March.
    private func cached() throws -> PackedPlanetData.Cached {
        PackedPlanetData.Cached(startDate: day(10), endDate: day(20), dayCount: 11, data: try computed(10, 20))
    }
    
    @Test(arguments: [
        (5, 25),  // grows both ends
        (12, 18), // shrinks both ends
        (5, 15),  // moves earlier
        (15, 25), // moves later
        (10, 20), // unchanged
        (1, 5),   // no overlap, before
        (25, 30), // no overlap, after
        (20, 22), // overlaps by one day
    ])
    func assembledBlobMatchesAFreshComputation(first: Int, last: Int) throws {
        let assembled = try PackedPlanetData.assemble(from: day(first), through: day(last), reusing: cached())
        let expected = try computed(first, last)
        #expect(assembled == expected)
    }
    
    @Test func assembleWithoutACacheComputesTheRange() throws {
        let assembled = try PackedPlanetData.assemble(from: day(1), through: day(5), reusing: nil)
        let expected = try computed(1, 5)
        #expect(assembled == expected)
    }
    
    /// Zeroed bytes of the wrong length stand in for a damaged cache: none may be reused.
    @Test func assembleIgnoresACacheWhoseSizeDoesNotMatchItsDayCount() throws {
        var damaged = try cached()
        damaged.data = Data(count: damaged.data.count - 1)
        let assembled = try PackedPlanetData.assemble(from: day(5), through: day(25), reusing: damaged)
        let expected = try computed(5, 25)
        #expect(assembled == expected)
    }
    
    @Test func decodeStopsAtATruncatedDay() throws {
        var data = try computed(1, 3)
        data.removeLast()
        let snapshot = StoreSnapshot(
            startDate: day(1), endDate: day(3), dayCount: 3,
            bodies: PlanetEngineClient.bodyNames, bytesPerDay: PlanetEngineClient.bytesPerDay,
            distanceScale: PlanetEngineClient.distanceScale, angleScale: PlanetEngineClient.angleScale,
            moonPhaseScale: PlanetEngineClient.moonPhaseScale, packedData: data,
            formatVersion: PlanetDataStore.currentFormatVersion
        )
        let decoded = PackedPlanetData.decode(snapshot)
        #expect(decoded.map(\.date) == [day(1), day(2)])
    }
}
