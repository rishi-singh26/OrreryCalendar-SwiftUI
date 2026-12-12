//
//  AutoPlaySettingsSection.swift
//  Orrery
//
//  The "Auto Play" section of `SettingsPanel`.
//

import SwiftUI

struct AutoPlaySettingsSection: View {
    @AppStorage(AppStorageKeys.autoPlayEnabled) private var autoPlayEnabled = true
    @AppStorage(AppStorageKeys.autoPlayRate) private var autoPlayRate: AutoPlayRate = AutoPlayRate.defaultRate
    @AppStorage(AppStorageKeys.autoPlayDirection) private var autoPlayDirection: AutoPlayDirection = AutoPlayDirection.defaultDirection
    @AppStorage(AppStorageKeys.autoPlayManualChange) private var autoPlayManualChange: AutoPlayManualChangeBehavior = AutoPlayManualChangeBehavior.defaultBehavior
    
    var body: some View {
        Section {
            Toggle(isOn: $autoPlayEnabled) {
                Label("Enable Auto Play", systemImage: "play.fill")
            }
            .settingChangeFeedback(autoPlayEnabled, pausesAutoPlay: false)
            
            if autoPlayEnabled {
                Picker(selection: $autoPlayRate) {
                    ForEach(AutoPlayRate.allCases) { rate in
                        Text(rate.label).tag(rate)
                    }
                } label: {
                    Label("Speed", systemImage: autoPlayRate.speedSystemName)
                }
                .settingChangeFeedback(autoPlayRate, pausesAutoPlay: false)
                
                Picker(selection: $autoPlayDirection) {
                    ForEach(AutoPlayDirection.allCases) { direction in
                        Text(direction.label).tag(direction)
                    }
                } label: {
                    Label("Direction", systemImage: autoPlayDirection.systemImage)
                }
                .settingChangeFeedback(autoPlayDirection, pausesAutoPlay: false)
                
                Toggle(isOn: $autoPlayManualChange.pausesOnInteraction) {
                    Label("Pause Auto Play on interaction", systemImage: "hand.tap")
                }
                .settingChangeFeedback(autoPlayManualChange, pausesAutoPlay: false)
            }
        } header: {
            Text("Auto Play")
        } footer: {
            Text("Shows a Play button that moves the date automatically. With \"Pause Auto Play on interaction\" on, tapping any button or changing a control pauses it. Dragging the timeline always pauses. Playback stops at the end of the cached range.")
        }
        .tint(.accentColor)
    }
}
