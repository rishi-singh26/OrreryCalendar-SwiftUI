//
//  ScrubberSettingsSection.swift
//  Orrery
//
//  The "Scrubber" section of `SettingsPanel`.
//

import SwiftUI

struct ScrubberSettingsSection: View {
    @AppStorage(AppStorageKeys.boundaryTickFrequency) private var boundaryTickFrequency: BoundaryTickFrequency = .defaultFrequency
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true
    
    var body: some View {
        Section {
            Picker(selection: $boundaryTickFrequency) {
                ForEach(BoundaryTickFrequency.allCases) { frequency in
                    Text(frequency.label).tag(frequency)
                }
            } label: {
                Label("Boundary Ticks", systemImage: "lines.measurement.horizontal.aligned.bottom")
            }
            .settingChangeFeedback(boundaryTickFrequency)
            
            Toggle(isOn: $hapticsEnabled) {
                Label("Haptic Feedback", systemImage: "lightspectrum.horizontal")
            }
            .settingChangeFeedback(hapticsEnabled)
        } header: {
            Text("Scrubber")
        } footer: {
            Text("Vibration feedback when scrubbing dates, tapping buttons, switching tabs and swiping app icons.")
        }
        .tint(.accentColor)
    }
}
