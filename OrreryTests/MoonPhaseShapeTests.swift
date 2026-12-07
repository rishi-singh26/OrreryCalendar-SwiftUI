//
//  MoonPhaseShapeTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import Orrery

struct MoonPhaseShapeTests {
    
    // MARK: - MoonPhaseShape checkpoints (spec §2)
    
    /// Even-odd point-in-polygon test over a sample grid, used to measure the shape's
    /// lit area without needing a rendering context.
    private static func litFraction(vertices: [CGPoint], radius r: Double, gridSize: Int = 200) -> Double {
        guard !vertices.isEmpty else { return 0 }
        var insideCount = 0
        var totalCount = 0
        for gy in 0..<gridSize {
            for gx in 0..<gridSize {
                let x = -r + (Double(gx) + 0.5) / Double(gridSize) * (2 * r)
                let y = -r + (Double(gy) + 0.5) / Double(gridSize) * (2 * r)
                guard x * x + y * y <= r * r else { continue } // only sample inside the disc
                totalCount += 1
                if pointInPolygon(CGPoint(x: x, y: y), vertices) {
                    insideCount += 1
                }
            }
        }
        guard totalCount > 0 else { return 0 }
        return Double(insideCount) / Double(totalCount)
    }
    
    private static func pointInPolygon(_ point: CGPoint, _ polygon: [CGPoint]) -> Bool {
        var inside = false
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let vi = polygon[i]
            let vj = polygon[j]
            if (vi.y > point.y) != (vj.y > point.y) {
                let slope = (point.x - vi.x) * (vj.y - vi.y) - (vj.x - vi.x) * (point.y - vi.y)
                if slope == 0 { return true }
                if (slope < 0) != (vj.y < vi.y) {
                    inside.toggle()
                }
            }
            j = i
        }
        return inside
    }
    
    /// Centroid x of the lit region — used to confirm *which* half is lit at the two
    /// "half lit" checkpoints, so waxing vs. waning can't be silently swapped.
    private static func litCentroidX(vertices: [CGPoint], radius r: Double, gridSize: Int = 200) -> Double {
        var sumX = 0.0
        var count = 0
        for gy in 0..<gridSize {
            for gx in 0..<gridSize {
                let x = -r + (Double(gx) + 0.5) / Double(gridSize) * (2 * r)
                let y = -r + (Double(gy) + 0.5) / Double(gridSize) * (2 * r)
                guard x * x + y * y <= r * r else { continue }
                if pointInPolygon(CGPoint(x: x, y: y), vertices) {
                    sumX += x
                    count += 1
                }
            }
        }
        guard count > 0 else { return 0 }
        return sumX / Double(count)
    }
    
    @Test func moonPhaseShape_newMoon_isDegenerate() throws {
        let r = 50.0
        let vertices = MoonPhaseShape.vertices(fraction: 0.0, radius: r, sampleCount: 64)
        let lit = Self.litFraction(vertices: vertices, radius: r)
        let expectedK = (1 - cos(0.0 * 2 * .pi)) / 2
        #expect(expectedK == 0)
        #expect(lit < 0.02, "new moon should be ~0% illuminated, got \(lit)")
    }
    
    @Test func moonPhaseShape_firstQuarter_rightHalfLit() throws {
        let r = 50.0
        let vertices = MoonPhaseShape.vertices(fraction: 0.25, radius: r, sampleCount: 64)
        let lit = Self.litFraction(vertices: vertices, radius: r)
        #expect(abs(lit - 0.5) < 0.03, "first quarter should be ~50% illuminated, got \(lit)")
        let centroidX = Self.litCentroidX(vertices: vertices, radius: r)
        #expect(centroidX > 0, "first quarter (waxing) should light the right half, centroid x = \(centroidX)")
    }
    
    @Test func moonPhaseShape_fullMoon_entireDiscLit() throws {
        let r = 50.0
        let vertices = MoonPhaseShape.vertices(fraction: 0.5, radius: r, sampleCount: 64)
        let lit = Self.litFraction(vertices: vertices, radius: r)
        let expectedK = (1 - cos(0.5 * 2 * .pi)) / 2
        #expect(expectedK == 1)
        #expect(lit > 0.97, "full moon should be ~100% illuminated, got \(lit)")
    }
    
    @Test func moonPhaseShape_lastQuarter_leftHalfLit() throws {
        let r = 50.0
        let vertices = MoonPhaseShape.vertices(fraction: 0.75, radius: r, sampleCount: 64)
        let lit = Self.litFraction(vertices: vertices, radius: r)
        #expect(abs(lit - 0.5) < 0.03, "last quarter should be ~50% illuminated, got \(lit)")
        let centroidX = Self.litCentroidX(vertices: vertices, radius: r)
        #expect(centroidX < 0, "last quarter (waning) should light the left half, centroid x = \(centroidX)")
    }
    
}
