//
//  SettingsPanel.swift
//  Orrery
//
//  Settings content (spec §6). Presentation (sheet/popover/ornament) is handled by
//  `orrerySettingsPresentation(isPresented:)` below, adapting per platform.
//

import SwiftUI

struct SettingsPanel: View {
    @Environment(DataController.self) private var dataController
    
    @AppStorage(AppStorageKeys.showOrbits) private var showOrbits = true
    @AppStorage(AppStorageKeys.showLabels) private var showLabels = true
    @AppStorage(AppStorageKeys.showSunHalo) private var showSunHalo = true
    @AppStorage(AppStorageKeys.showMoonSizeScrubber) private var showMoonSizeScrubber = true
    @AppStorage(AppStorageKeys.appearanceMode) private var appearanceMode: AppearanceMode = .system
    @AppStorage(AppStorageKeys.rangeYears) private var rangeYears = DataController.defaultRangeYears
    @AppStorage(AppStorageKeys.boundaryTickFrequency) private var boundaryTickFrequency: BoundaryTickFrequency = .defaultFrequency
    @AppStorage(AppStorageKeys.syncPlanetDetailDate) private var syncPlanetDetailDate = true
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(AppStorageKeys.autoPlayEnabled) private var autoPlayEnabled = true
    @AppStorage(AppStorageKeys.autoPlayRate) private var autoPlayRate: AutoPlayRate = AutoPlayRate.defaultRate
    @AppStorage(AppStorageKeys.autoPlayDirection) private var autoPlayDirection: AutoPlayDirection = AutoPlayDirection.defaultDirection
    @AppStorage(AppStorageKeys.autoPlayManualChange) private var autoPlayManualChange: AutoPlayManualChangeBehavior = AutoPlayManualChangeBehavior.defaultBehavior
    @AppStorage(AppStorageKeys.autoUpdateCheck) private var autoUpdateCheck = true
    
    @State private var isCheckingForUpdate = false
    /// Outcome of the last manual check, when there's no update to show.
    @State private var updateStatus: String?
    @State private var foundUpdate: AppUpdate?
    
#if os(macOS)
    @Environment(\.openWindow) private var openWindow
#else
    @State private var showAcknowledgements = false
#endif
    
#if os(iOS)
    @State private var showIconPicker: Bool = false
#endif
    
#if DEBUG
    @State private var showNotificationTest = false
#endif
    
    private static let rangePresets = [5, 10, 15, 20, 50, 100]
    
    var body: some View {
        Form {
            Section("Display") {
                Toggle(isOn: $showOrbits) {
                    Label("Show Orbits", systemImage: "circle.circle")
                }
                .settingChangeFeedback(showOrbits)
                Toggle(isOn: $showLabels) {
                    Label("Planet Labels", systemImage: "circle")
                }
                .settingChangeFeedback(showLabels)
                Toggle(isOn: $showSunHalo) {
                    Label("Sun Halo", systemImage: "sun.max.circle")
                }
                .settingChangeFeedback(showSunHalo)
                Toggle(isOn: $showMoonSizeScrubber) {
                    Label("Moon Size Control", systemImage: "moonphase.first.quarter")
                }
                .settingChangeFeedback(showMoonSizeScrubber)
                Picker(selection: $appearanceMode) {
                    Label("System", systemImage: "iphone.gen2").tag(AppearanceMode.system)
                    Label("Light", systemImage: "sun.max").tag(AppearanceMode.light)
                    Label("Dark", systemImage: "moon.stars").tag(AppearanceMode.dark)
                } label: {
                    Label {
                        Text("Appearance")
                    } icon: {
                        AppearanceIconView(size: DeviceType.isMac ? 12 : 22, tint: DeviceType.isMac ? nil : .accentColor)
                            .foregroundStyle(.primary)
                    }
                }
                .settingChangeFeedback(appearanceMode)
            }
            .tint(.accentColor)
            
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
            
            
            Section {
                if dataController.isReady {
                    Text("Cached: \(rangeDescription)")
                        .foregroundStyle(.secondary)
                }
                
                Picker(selection: rangeSelection) {
                    ForEach(Self.rangePresets, id: \.self) { years in
                        Text("±\(years) years").tag(years)
                    }
                } label: {
                    Label("Extend range", systemImage: "minus.plus.lines.measurement.horizontal.aligned.bottom")
                }
                .disabled(dataController.isComputing)
                .settingChangeFeedback(rangeYears)
                
                if dataController.isComputing {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.regular)
                        Text("Computing…")
                            .foregroundStyle(.secondary)
                    }
                }
                
                if let error = dataController.lastErrorMessage {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(ThemeColors.errorText)
                        AppButton("Retry") {
                            applyRange(toYears: rangeYears)
                        }
                        .disabled(dataController.isComputing)
                    }
                }
            } header: {
                Text("Date range")
            } footer: {
                Text("How far before and after today's date to cache planet positions for scrubbing. Larger ranges use more compute and storage.")
            }
            
            Section {
                Toggle(isOn: $autoUpdateCheck) {
                    Label("Check Automatically", systemImage: "clock.arrow.circlepath")
                }
                .settingChangeFeedback(autoUpdateCheck)
                
                AppButton(action: checkForUpdate) {
                    Label("Check for Updates", systemImage: "arrow.2.circlepath")
                }
                .disabled(isCheckingForUpdate)
                
                if isCheckingForUpdate {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.regular)
                        Text("Checking…")
                            .foregroundStyle(.secondary)
                    }
                } else if let updateStatus {
                    Text(updateStatus)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Updates")
            } footer: {
                Text("Checking asks Apple for the latest version on the App Store. You have version \(AppUpdateController.shared.currentVersion ?? "unknown").")
            }
            .tint(.accentColor)
            
#if os(iOS)
            Section("App Icon") {
                AppButton {
                    showIconPicker.toggle()
                } label: {
                    HStack {
                        Label {
                            Text("Change App Icon")
                        } icon: {
                            Image(systemName: "app.badge.checkmark")
                                .foregroundStyle(.accent)
                        }
                        
                        Spacer()
                        Image(AppIcon.current.previewImageName)
                            .resizable()
                            .frame(width: 30, height: 30)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(.separator, lineWidth: 1)
                            )
                    }
                }
                .foregroundStyle(.primary)
                .appIconPicker(isPresented: $showIconPicker)
            }
#endif
            
            Section("About") {
                AppButton {
#if os(macOS)
                    openWindow(id: AcknowledgementsView.windowID)
#else
                    showAcknowledgements = true
#endif
                } label: {
                    Label("Acknowledgements", systemImage: "heart.text.square")
                }
            }
            .tint(.accentColor)
            
#if DEBUG
            Section {
                Button("Notification Test") {
                    showNotificationTest = true
                }
            } header: {
                Text("Developer")
            } footer: {
                Text("Launch sample in-app notifications and toasts.")
            }
#endif
            
        }
        .formStyle(.grouped)
        .frame(minHeight: DeviceType.isIpad ? 450 : 360)
        .frame(minWidth: 350, idealWidth: 400)
        .scrollIndicators(.hidden)
        // Presented from here rather than by `appUpdatePrompt()`, which sits below the iPad
        // popover and doesn't exist in the macOS Settings window.
        .sheet(item: presentedUpdate) { update in
            AppUpdateView(update: update)
        }
#if os(iOS)
        .sheet(isPresented: $showAcknowledgements) {
            AcknowledgementsView()
        }
#endif
#if DEBUG
        .sheet(isPresented: $showNotificationTest) {
            NotificationTestView()
        }
#endif
    }
    
    private var presentedUpdate: Binding<AppUpdate?> {
        Binding(
            get: { foundUpdate },
            set: { newValue in
                if newValue == nil, let foundUpdate {
                    AppUpdateController.shared.dismiss(foundUpdate)
                }
                foundUpdate = newValue
            }
        )
    }
    
    private func checkForUpdate() {
        guard !isCheckingForUpdate else { return }
        isCheckingForUpdate = true
        updateStatus = nil
        Task { @MainActor in
            defer { isCheckingForUpdate = false }
            do {
                switch try await AppUpdateController.shared.check() {
                case .updateAvailable(let update):
                    foundUpdate = update
                case .upToDate:
                    updateStatus = "No newer version is available for this device."
                case .notListed:
                    updateStatus = "No App Store listing was found."
                }
            } catch {
                updateStatus = "Couldn't check for updates. Please try again."
            }
        }
    }
    
    /// Updates the cached range and, once that has finished successfully, tells the user.
    /// The wait runs in its own task rather than being tied to this view, so the
    /// notification still appears if Settings is dismissed while the range is computing.
    private func applyRange(toYears years: Int) {
        guard let task = dataController.setRange(toYears: years) else { return }
        let controller = dataController
        Task { @MainActor in
            await task.value
            // On failure Settings already shows the error (with Retry); don't announce success.
            guard controller.lastErrorMessage == nil else { return }
            InAppNotificationManager.shared.showNotification(
                title: nil,
                message: "Planet positions are now cached\nfor ±\(years) years around today.",
                type: .success,
                timing: .extraLong,
                autoDismiss: true
            )
        }
    }
    
    private var rangeSelection: Binding<Int> {
        Binding(
            get: { rangeYears },
            set: { newValue in
                rangeYears = newValue
                applyRange(toYears: newValue)
            }
        )
    }
    
    private var rangeDescription: String {
        guard dataController.isReady else { return "" }
        let startYear = UTCDay.calendar.component(.year, from: dataController.startDate)
        let endYear = UTCDay.calendar.component(.year, from: dataController.endDate)
        return "±\(dataController.coveredYears) years (\(startYear)–\(endYear))"
    }
}
