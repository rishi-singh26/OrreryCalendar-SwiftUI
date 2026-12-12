//
//  PlanetDetailSettingsSection.swift
//  Orrery
//
//  The "Planet Detail" section of `SettingsPanel`.
//

import SwiftUI

struct PlanetDetailSettingsSection: View {
    @AppStorage(AppStorageKeys.syncPlanetDetailDate) private var syncPlanetDetailDate = true
    
    var body: some View {
        Section {
            Toggle(isOn: $syncPlanetDetailDate) {
                Label("Sync Planet Detail Date", systemImage: "calendar.circle")
            }
            .settingChangeFeedback(syncPlanetDetailDate)
        } header: {
            Text("Planet Detail")
        } footer: {
            Text("Keep the date shown in the Planet Detail panel synced with the main timeline on the home page. Turn off to browse a planet's dates on its own, without moving the main timeline.")
        }
        .tint(.accentColor)
    }
}
