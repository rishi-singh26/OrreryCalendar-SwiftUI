//
//  BoundaryTickFrequencyTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import Orrery

struct BoundaryTickFrequencyTests {
    
    @Test func boundaryTickFrequency_persistedFallsBackToDefaultAndRoundTrips() throws {
        let key = AppStorageKeys.boundaryTickFrequency
        let original = UserDefaults.standard.string(forKey: key)
        defer {
            if let original {
                UserDefaults.standard.set(original, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        
        UserDefaults.standard.removeObject(forKey: key)
        #expect(BoundaryTickFrequency.persisted == BoundaryTickFrequency.defaultFrequency)
        
        UserDefaults.standard.set(BoundaryTickFrequency.weekly.rawValue, forKey: key)
        #expect(BoundaryTickFrequency.persisted == .weekly)
    }
    
}
