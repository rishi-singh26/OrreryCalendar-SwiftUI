//
//  ScrubTimelineMathTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import Orrery

struct ScrubTimelineMathTests {
    
    // MARK: - ScrubTimelineMath boundary-tick computations (Orrery/Features/Timeline/ScrubTimelineMath.swift)
    
    /// Naive, unoptimized reference implementation of `weekStartIndices` — the shape
    /// the production code used before being optimized to do one `Calendar` lookup
    /// total instead of one per week. Used only to cross-check the optimized version
    /// produces identical output, so the optimization can't have silently changed
    /// which days get marked as boundary ticks.
    private static func naiveWeekStartIndices(minDate: Date, maxDate: Date) -> Set<Int> {
        guard maxDate >= minDate else { return [] }
        let calendar = UTCDay.calendar
        var indices = Set<Int>()
        var cursor = calendar.dateInterval(of: .weekOfYear, for: minDate)?.start ?? minDate
        while cursor <= maxDate {
            if cursor >= minDate, let idx = try? UTCDay.dayCount(from: minDate, to: cursor) {
                indices.insert(idx)
            }
            guard let next = calendar.date(byAdding: .day, value: 7, to: cursor) else { break }
            cursor = next
        }
        return indices
    }
    
    @Test func weekStartIndices_matchesNaiveCalendarWalk_acrossVariedRanges() throws {
        let cases: [(minDate: Date, maxDate: Date)] = [
            // minDate exactly on a week start (2026-01-04 is a Sunday).
            (utcDate(year: 2026, month: 1, day: 4), utcDate(year: 2026, month: 3, day: 1)),
            // minDate mid-week (a Wednesday).
            (utcDate(year: 2026, month: 1, day: 7), utcDate(year: 2026, month: 3, day: 1)),
            // A short range with no week boundary inside it at all.
            (utcDate(year: 2026, month: 1, day: 7), utcDate(year: 2026, month: 1, day: 9)),
            // Degenerate single-day range.
            (utcDate(year: 2026, month: 1, day: 7), utcDate(year: 2026, month: 1, day: 7)),
            // A multi-year range spanning a leap year, to exercise many weeks at once.
            (utcDate(year: 2024, month: 1, day: 1), utcDate(year: 2029, month: 1, day: 1)),
        ]
        
        for (minDate, maxDate) in cases {
            let optimized = ScrubTimelineMath.weekStartIndices(minDate: minDate, maxDate: maxDate)
            let naive = Self.naiveWeekStartIndices(minDate: minDate, maxDate: maxDate)
            #expect(optimized == naive, "mismatch for \(minDate)...\(maxDate): optimized has \(optimized.count) indices, naive has \(naive.count)")
        }
    }
    
    @Test func weekStartIndices_alignsToUTCCalendarSunday() throws {
        // `UTCDay.calendar` has no explicit locale, so its `firstWeekday` must be the
        // locale-independent Gregorian default (1 == Sunday) for "Weekly" boundary
        // ticks to land on a consistent, predictable weekday for every user.
        #expect(UTCDay.calendar.firstWeekday == 1)
        
        // 2026-01-04 is a Sunday; every 7th day after it should be a boundary index.
        let minDate = utcDate(year: 2026, month: 1, day: 4)
        let maxDate = utcDate(year: 2026, month: 2, day: 1)
        let indices = ScrubTimelineMath.weekStartIndices(minDate: minDate, maxDate: maxDate)
        #expect(indices == [0, 7, 14, 21, 28])
    }
    
    @Test func fixedCadenceIndices_alwaysIncludesMinDateAndSteps() throws {
        let minDate = utcDate(year: 2026, month: 1, day: 1)
        let maxDate = utcDate(year: 2026, month: 2, day: 1) // 31 days later
        
        let every10 = ScrubTimelineMath.fixedCadenceIndices(minDate: minDate, maxDate: maxDate, intervalDays: 10)
        #expect(every10 == [0, 10, 20, 30])
        
        let every15 = ScrubTimelineMath.fixedCadenceIndices(minDate: minDate, maxDate: maxDate, intervalDays: 15)
        #expect(every15 == [0, 15, 30])
    }
    
    @Test func crossesBoundary_excludesFromIndexIncludesToIndex_bothDirections() throws {
        let boundaries: Set<Int> = [0, 10, 20]
        
        // Landing exactly on a boundary fires, in either direction.
        #expect(ScrubTimelineMath.crossesBoundary(fromIndex: 9, toIndex: 10, boundaryIndices: boundaries))
        #expect(ScrubTimelineMath.crossesBoundary(fromIndex: 11, toIndex: 10, boundaryIndices: boundaries))
        // Moving away from a boundary already landed on does not re-fire.
        #expect(!ScrubTimelineMath.crossesBoundary(fromIndex: 10, toIndex: 12, boundaryIndices: boundaries))
        #expect(!ScrubTimelineMath.crossesBoundary(fromIndex: 10, toIndex: 8, boundaryIndices: boundaries))
        // A multi-day jump that passes over (without landing exactly on) a boundary still fires.
        #expect(ScrubTimelineMath.crossesBoundary(fromIndex: 5, toIndex: 15, boundaryIndices: boundaries))
        // No boundary anywhere in the traversed range.
        #expect(!ScrubTimelineMath.crossesBoundary(fromIndex: 1, toIndex: 3, boundaryIndices: boundaries))
        // No-op (same index) never fires.
        #expect(!ScrubTimelineMath.crossesBoundary(fromIndex: 10, toIndex: 10, boundaryIndices: boundaries))
    }
    
    @Test func boundaryIndices_dispatchesToTheRightFrequency() throws {
        let minDate = utcDate(year: 2026, month: 1, day: 4) // a Sunday
        let maxDate = utcDate(year: 2026, month: 2, day: 1)
        #expect(ScrubTimelineMath.boundaryIndices(minDate: minDate, maxDate: maxDate, frequency: .weekly)
                == ScrubTimelineMath.weekStartIndices(minDate: minDate, maxDate: maxDate))
        #expect(ScrubTimelineMath.boundaryIndices(minDate: minDate, maxDate: maxDate, frequency: .monthly)
                == ScrubTimelineMath.monthStartIndices(minDate: minDate, maxDate: maxDate))
        #expect(ScrubTimelineMath.boundaryIndices(minDate: minDate, maxDate: maxDate, frequency: .every10Days)
                == ScrubTimelineMath.fixedCadenceIndices(minDate: minDate, maxDate: maxDate, intervalDays: 10))
        #expect(ScrubTimelineMath.boundaryIndices(minDate: minDate, maxDate: maxDate, frequency: .every15Days)
                == ScrubTimelineMath.fixedCadenceIndices(minDate: minDate, maxDate: maxDate, intervalDays: 15))
    }
    
}
