//
//  UTCDayTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import Orrery

struct UTCDayTests {
    
    /// "Today" must resolve from the device's *local* calendar day, not whatever UTC's
    /// date happens to be — otherwise a user far from UTC sees the wrong physical day.
    @Test func todayResolution_farFromUTC() throws {
        // UTC+13: local time is already tomorrow relative to UTC for part of the day.
        var aheadCalendar = Calendar(identifier: .gregorian)
        aheadCalendar.timeZone = TimeZone(identifier: "Pacific/Tongatapu")! // UTC+13
        // 2026-01-04 23:00 UTC == 2026-01-05 12:00 local (Tongatapu).
        let utcLateNight = utcDate(year: 2026, month: 1, day: 4).addingTimeInterval(23 * 3600)
        let localDay = aheadCalendar.dateComponents([.year, .month, .day], from: utcLateNight)
        #expect(localDay.day == 5, "sanity: local day should already be the 5th in UTC+13")
        
        // UTC-11: local time lags a full calendar day behind UTC for part of the day.
        var behindCalendar = Calendar(identifier: .gregorian)
        behindCalendar.timeZone = TimeZone(identifier: "Pacific/Niue")! // UTC-11
        // 2026-01-05 02:00 UTC == 2026-01-04 15:00 local (Niue).
        let utcEarlyMorning = utcDate(year: 2026, month: 1, day: 5).addingTimeInterval(2 * 3600)
        let localDayBehind = behindCalendar.dateComponents([.year, .month, .day], from: utcEarlyMorning)
        #expect(localDayBehind.day == 4, "sanity: local day should still be the 4th in UTC-11")
        
        // UTCDay.todayAsUTCMidnight(deviceCalendar:) must map each of these to the
        // *local* calendar day's UTC-keyed midnight, not the UTC calendar day.
        let resolvedAhead = UTCDay.todayAsUTCMidnight(deviceCalendar: aheadCalendar)
        let resolvedBehind = UTCDay.todayAsUTCMidnight(deviceCalendar: behindCalendar)
        // Both are computed from the *actual current moment*, so we can only assert
        // internal consistency: the resolved date's UTC day-of-month must equal the
        // local calendar's day-of-month at "now" for that time zone.
        let nowInAhead = aheadCalendar.dateComponents([.year, .month, .day], from: Date())
        let nowInBehind = behindCalendar.dateComponents([.year, .month, .day], from: Date())
        let resolvedAheadComponents = UTCDay.calendar.dateComponents([.year, .month, .day], from: resolvedAhead)
        let resolvedBehindComponents = UTCDay.calendar.dateComponents([.year, .month, .day], from: resolvedBehind)
        #expect(resolvedAheadComponents.day == nowInAhead.day)
        #expect(resolvedAheadComponents.month == nowInAhead.month)
        #expect(resolvedAheadComponents.year == nowInAhead.year)
        #expect(resolvedBehindComponents.day == nowInBehind.day)
        #expect(resolvedBehindComponents.month == nowInBehind.month)
        #expect(resolvedBehindComponents.year == nowInBehind.year)
    }
    
    @Test func dayCount_leapYearHandledByCalendar() throws {
        // 2026-01-01 -> 2027-01-01 spans all of 2026, which is not a leap year (365
        // days). 2028-01-01 -> 2029-01-01 spans all of 2028, which is (Feb 29 2028
        // exists, 366 days). Calendar-based day counting must reflect that
        // automatically rather than assuming 365 days per year.
        let nonLeapStart = utcDate(year: 2026, month: 1, day: 1)
        let nonLeapEnd = utcDate(year: 2027, month: 1, day: 1)
        let leapStart = utcDate(year: 2028, month: 1, day: 1)
        let leapEnd = utcDate(year: 2029, month: 1, day: 1)
        let nonLeapSpan = try UTCDay.dayCount(from: nonLeapStart, to: nonLeapEnd)
        let leapSpan = try UTCDay.dayCount(from: leapStart, to: leapEnd)
        #expect(nonLeapSpan == 365)
        #expect(leapSpan == 366)
    }
    
}
