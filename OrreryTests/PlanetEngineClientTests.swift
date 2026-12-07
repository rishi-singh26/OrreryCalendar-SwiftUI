//
//  PlanetEngineClientTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import AstronomyEngineSwift
@testable import Orrery

struct PlanetEngineClientTests {
    
    /// The first and last day of a packed blob must decode correctly — off-by-one
    /// errors at array/blob boundaries are the most common bug class here.
    @Test func packedData_boundaryDaysDecodeCorrectly() throws {
        let start = utcDate(year: 2026, month: 1, day: 4)
        let end = utcDate(year: 2026, month: 1, day: 10) // 7 days inclusive
        let packed = try PlanetEngineClient.computePackedData(fromUTCDay: start, throughUTCDay: end)
        let dayCount = try UTCDay.dayCount(from: start, to: end) + 1
        #expect(dayCount == 7)
        #expect(packed.count == dayCount * PlanetEngineClient.bytesPerDay)
        
        // First day's first field (Mercury distance×1000) should match the direct
        // engine call for `start`.
        let firstRawDistance = packed.readUInt16LE(at: 0)
        let directFirstDistance = try AstronomyEngine.helioDistance(body: .mercury, date: start)
        #expect(firstRawDistance != nil)
        #expect(abs(Double(firstRawDistance!) / PlanetEngineClient.distanceScale - directFirstDistance) < 0.01)
        
        // Last day's moon-phase field (final 2 bytes of the blob) should match the
        // direct engine call for `end`.
        let lastDayBase = (dayCount - 1) * PlanetEngineClient.bytesPerDay
        let lastMoonOffset = lastDayBase + PlanetEngineClient.bytesPerDay - 2
        let lastRawMoon = packed.readUInt16LE(at: lastMoonOffset)
        let directLastMoon = try AstronomyEngine.moonPhase(date: end)
        #expect(lastRawMoon != nil)
        #expect(abs(Double(lastRawMoon!) / PlanetEngineClient.moonPhaseScale - directLastMoon) < 0.01)
        
        // Reading just past the end of the blob must fail gracefully, not trap.
        #expect(packed.readUInt16LE(at: packed.count - 1) == nil)
        #expect(packed.readUInt16LE(at: packed.count) == nil)
    }
    
}
