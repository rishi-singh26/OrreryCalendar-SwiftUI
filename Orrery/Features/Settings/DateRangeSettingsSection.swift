//
//  DateRangeSettingsSection.swift
//  Orrery
//
//  The "Date range" section of `SettingsPanel`: how far around today planet positions
//  are cached.
//

import SwiftUI

struct DateRangeSettingsSection: View {
    @Environment(DataController.self) private var dataController
    
    @AppStorage(AppStorageKeys.rangeYears) private var rangeYears = DataController.defaultRangeYears
    
    private static let rangePresets = [5, 10, 15, 20, 50, 100]
    
    var body: some View {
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
