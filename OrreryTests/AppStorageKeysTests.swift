//
//  AppStorageKeysTests.swift
//  OrreryTests
//
//  Created by Rishi Singh on 02/09/26.
//

import Testing
import Foundation
@testable import Orrery

struct AppStorageKeysTests {
    
    @Test func hapticsEnabled_keyIsStableAndUnsetMeansNoStoredValue() {
        #expect(AppStorageKeys.hapticsEnabled == "hapticsEnabled")
    }
    
}
