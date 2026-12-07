//
//  OrreryGeometryTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import Orrery

struct OrreryGeometryTests {
    
    // MARK: - OrreryGeometry.interpolatedAngleDeg (sweep direction)
    //
    // `interpolatedAngleDeg` must sweep in the *given* direction even when that's not
    // the shorter arc — this is what makes `OrreryView`'s launch entrance always
    // clockwise and its date-jump transitions forward/backward-in-time-aware, rather
    // than picking whichever way happens to be shorter.
    
    /// Normalizes an angle into `[0, 360)` — `interpolatedAngleDeg` doesn't itself wrap
    /// its output into that range (its raw result can exceed 360 or go negative), so
    /// tests compare against the normalized form when checking *which* angle a raw
    /// result represents.
    private static func normalizedDeg(_ deg: Double) -> Double {
        let m = deg.truncatingRemainder(dividingBy: 360)
        return m < 0 ? m + 360 : m
    }
    
    @Test func interpolatedAngleDeg_counterClockwise_shortForwardSweep_crossesZeroBoundary() throws {
        // 350° -> 10°: the short way is 20° forward (increasing, crossing the 360°/0°
        // boundary), which also happens to be the counter-clockwise direction here.
        let start = 350.0
        let end = 10.0
        var previous = start
        for step in 1...10 {
            let progress = Double(step) / 10
            let angle = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: progress, direction: .counterClockwise)
            #expect(angle > previous, "counter-clockwise sweep should keep increasing, got \(angle) after \(previous)")
            previous = angle
        }
        #expect(abs(Self.normalizedDeg(previous) - end) < 0.0001)
    }
    
    @Test func interpolatedAngleDeg_clockwise_shortBackwardSweep_crossesZeroBoundary() throws {
        // 10° -> 350°: the short way is 20° backward (decreasing, crossing the
        // 360°/0° boundary), which also happens to be the clockwise direction here.
        let start = 10.0
        let end = 350.0
        var previous = start
        for step in 1...10 {
            let progress = Double(step) / 10
            let angle = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: progress, direction: .clockwise)
            #expect(angle < previous, "clockwise sweep should keep decreasing, got \(angle) after \(previous)")
            previous = angle
        }
        #expect(abs(Self.normalizedDeg(previous) - end) < 0.0001)
    }
    
    @Test func interpolatedAngleDeg_counterClockwise_forcedTheLongWayWhenShortPathIsClockwise() throws {
        // 10° -> 350°: the *short* path is clockwise (20°, backward). Forcing
        // counter-clockwise must instead take the long way around (340°, forward),
        // so the midpoint should land on the far side, near 180°, not near 190°.
        let start = 10.0
        let end = 350.0
        let midpoint = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: 0.5, direction: .counterClockwise)
        #expect(abs(Self.normalizedDeg(midpoint) - 180) < 0.0001, "expected the long-way midpoint near 180°, got \(Self.normalizedDeg(midpoint))")
        let atOne = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: 1, direction: .counterClockwise)
        #expect(abs(Self.normalizedDeg(atOne) - end) < 0.0001)
    }
    
    @Test func interpolatedAngleDeg_clockwise_forcedTheLongWayWhenShortPathIsCounterClockwise() throws {
        // 350° -> 10°: the *short* path is counter-clockwise (20°, forward). Forcing
        // clockwise must instead take the long way around (340°, backward), so the
        // midpoint should land on the far side, near 180°.
        let start = 350.0
        let end = 10.0
        let midpoint = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: 0.5, direction: .clockwise)
        #expect(abs(Self.normalizedDeg(midpoint) - 180) < 0.0001, "expected the long-way midpoint near 180°, got \(Self.normalizedDeg(midpoint))")
        let atOne = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: 1, direction: .clockwise)
        #expect(abs(Self.normalizedDeg(atOne) - end) < 0.0001)
    }
    
    @Test func interpolatedAngleDeg_sameAngle_staysPutRegardlessOfDirection() throws {
        // Equal angles (including two different representations of the same angle,
        // 0° and 360°) must not produce a spurious full-circle sweep in either
        // direction.
        let pairs: [(Double, Double)] = [(42, 42), (0, 360), (360, 0)]
        let directions: [OrreryGeometry.SweepDirection] = [.clockwise, .counterClockwise]
        for (start, end) in pairs {
            for direction in directions {
                for progress in [0.0, 0.25, 0.5, 0.75, 1.0] {
                    let result = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: progress, direction: direction)
                    #expect(abs(result - start) < 0.0001, "\(direction) at progress \(progress) from \(start) to \(end) should stay put, got \(result)")
                }
            }
        }
    }
    
    @Test func interpolatedAngleDeg_endpoints_matchStartAndEnd() throws {
        let start = 200.0
        let end = 40.0
        for direction: OrreryGeometry.SweepDirection in [.clockwise, .counterClockwise] {
            let atZero = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: 0, direction: direction)
            let atOne = OrreryGeometry.interpolatedAngleDeg(from: start, to: end, progress: 1, direction: direction)
            #expect(abs(atZero - start) < 0.0001)
            #expect(abs(Self.normalizedDeg(atOne) - Self.normalizedDeg(end)) < 0.0001)
        }
    }
    
}
