//
//  TestSupport.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Foundation

/// Midnight UTC on the given Gregorian day.
func utcDate(year: Int, month: Int, day: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    return calendar.date(from: components)!
}
