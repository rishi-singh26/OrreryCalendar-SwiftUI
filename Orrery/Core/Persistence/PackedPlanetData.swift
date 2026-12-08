//
//  PackedPlanetData.swift
//  Orrery
//
//  Pure functions over the packed per-day blob (see `PlanetEngineClient` for its layout):
//  assembling the blob for a new date range, and decoding it into `DaySnapshot`s. No
//  state and no SwiftData, so they're safe to run off the main actor and easy to test.
//

import Foundation

nonisolated enum PackedPlanetData {
    /// An already-computed blob and the days it covers.
    struct Cached: Sendable {
        var startDate: Date
        var endDate: Date
        var dayCount: Int
        var data: Data
    }
    
    /// The blob for the inclusive UTC day range `newStart...newEnd`. Whatever `cached`
    /// already holds of that range is reused and only the missing days are computed, so
    /// this handles growing, shrinking and moving the range alike.
    static func assemble(from newStart: Date, through newEnd: Date, reusing cached: Cached?) throws -> Data {
        // A blob whose size doesn't match its day count can't be sliced by day offset, so
        // it isn't reused. Nor is one that doesn't overlap the new range: "today" can move
        // past the whole cached range if the app sat unused for long enough, and the
        // prefix/suffix math below assumes the missing days border the cached ones.
        guard
            let cached,
            cached.data.count == cached.dayCount * PlanetEngineClient.bytesPerDay,
            max(newStart, cached.startDate) <= min(newEnd, cached.endDate)
                else {
            return try PlanetEngineClient.computePackedData(fromUTCDay: newStart, throughUTCDay: newEnd)
        }
        
        var result = Data()
        
        if newStart < cached.startDate {
            let beforeEnd = UTCDay.previousDay(before: cached.startDate)
            result.append(try PlanetEngineClient.computePackedData(fromUTCDay: newStart, throughUTCDay: beforeEnd))
        }
        
        let overlapStart = max(newStart, cached.startDate)
        let overlapEnd = min(newEnd, cached.endDate)
        let startOffset = try UTCDay.dayCount(from: cached.startDate, to: overlapStart)
        let overlapDayCount = try UTCDay.dayCount(from: overlapStart, to: overlapEnd) + 1
        let byteStart = cached.data.startIndex + startOffset * PlanetEngineClient.bytesPerDay
        let byteEnd = byteStart + overlapDayCount * PlanetEngineClient.bytesPerDay
        guard byteStart >= cached.data.startIndex, byteEnd <= cached.data.endIndex else {
            throw DataLayerError(message: "cached planet data does not cover its recorded range")
        }
        result.append(cached.data.subdata(in: byteStart..<byteEnd))
        
        if newEnd > cached.endDate {
            let afterStart = UTCDay.nextDay(after: cached.endDate)
            result.append(try PlanetEngineClient.computePackedData(fromUTCDay: afterStart, throughUTCDay: newEnd))
        }
        
        return result
    }
    
    /// Decodes a stored blob using the layout recorded alongside it. Guards against a
    /// truncated/corrupt blob at the array boundary by stopping cleanly rather than trapping.
    static func decode(_ snapshot: StoreSnapshot) -> [DaySnapshot] {
        guard snapshot.dayCount > 0 else { return [] }
        var result: [DaySnapshot] = []
        result.reserveCapacity(snapshot.dayCount)
        let data = snapshot.packedData
        
        for day in 0..<snapshot.dayCount {
            guard let date = UTCDay.calendar.date(byAdding: .day, value: day, to: snapshot.startDate) else {
                break
            }
            var offset = day * snapshot.bytesPerDay
            var planets: [PlanetValue] = []
            planets.reserveCapacity(snapshot.bodies.count)
            var truncated = false
            
            for name in snapshot.bodies {
                guard
                    let rawDistance = data.readUInt16LE(at: offset),
                    let rawAngle = data.readUInt16LE(at: offset + 2)
                        else {
                    truncated = true
                    break
                }
                offset += 4
                planets.append(PlanetValue(
                    name: name,
                    distanceAU: Double(rawDistance) / snapshot.distanceScale,
                    angleDeg: Double(rawAngle) / snapshot.angleScale
                ))
            }
            
            guard !truncated, let rawMoon = data.readUInt16LE(at: offset) else { break }
            result.append(DaySnapshot(
                date: date,
                planets: planets,
                moonPhaseDeg: Double(rawMoon) / snapshot.moonPhaseScale
            ))
        }
        return result
    }
}
