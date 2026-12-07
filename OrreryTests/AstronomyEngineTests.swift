//
//  AstronomyEngineTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import AstronomyEngineSwift
@testable import Orrery

struct AstronomyEngineTests {
    
    // MARK: - AstronomyEngine reference values (spec §4)
    //
    // Confirmed-correct reference values for 2026-01-04 UTC, carried over from the
    // already-validated web prototype. If these don't match within ~0.01, something in
    // the port is wired wrong (wrong body enum, wrong angle convention, wrong time
    // construction) and must be fixed before anything downstream is trusted.
    
    @Test func referenceValues_2026_01_04() throws {
        let date = utcDate(year: 2026, month: 1, day: 4)
        
        let expected: [(CelestialBody, Double, Double)] = [
            (.mercury, 0.4659, 250.92),
            (.venus, 0.7276, 282.13),
            (.earth, 0.9833, 103.63),
            (.mars, 1.4256, 285.95),
            (.jupiter, 5.2131, 109.58),
            (.saturn, 9.5178, 2.02),
            (.uranus, 19.4894, 59.94),
            (.neptune, 29.8853, 1.38),
        ]
        
        for (body, expectedAU, expectedDeg) in expected {
            let au = try AstronomyEngine.helioDistance(body: body, date: date)
            let deg = try AstronomyEngine.eclipticLongitude(body: body, date: date)
            #expect(abs(au - expectedAU) < 0.01, "\(body) distance: got \(au), expected \(expectedAU)")
            #expect(abs(deg - expectedDeg) < 0.01, "\(body) angle: got \(deg), expected \(expectedDeg)")
        }
        
        let moonPhase = try AstronomyEngine.moonPhase(date: date)
        #expect(abs(moonPhase - 188.01) < 0.01, "moon phase: got \(moonPhase), expected 188.01")
    }
    
}
