//
//  DuoSheets.swift
//  Orrery
//
//  `DuoScreenView`'s secondary surfaces, driven by `viewModel.controlPresentationState`.
//  They're system sheets, so they stay clear of the fold. On the inner display the date
//  picker, saved dates and settings sit on the trailing side to leave the chart visible.
//

#if os(iOS)
import SwiftUI

@available(iOS 27.1, *)
private struct DuoSheetsModifier: ViewModifier {
    @Environment(DataController.self) private var dataController

    let viewModel: ContentViewModel
    let theme: ThemeColors

    private var presentedSheet: Binding<ControlPresentationState?> {
        Binding(
            get: { viewModel.controlPresentationState == .none ? nil : viewModel.controlPresentationState },
            set: { viewModel.controlPresentationState = $0 ?? .none }
        )
    }

    func body(content: Content) -> some View {
        content.sheet(item: presentedSheet) { sheet in
            switch sheet {
            case .datePicker:
                panel("Choose Date") {
                    ScrollView {
                        DatePicker(
                            "Date",
                            selection: viewModel.animatedDateBinding(dataController: dataController),
                            in: dataController.startDate...dataController.endDate,
                            displayedComponents: .date
                        )
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .padding(.horizontal)
                    }
                }
                .presentationCompactAdaptation(.popover)
            case .savedItems:
                panel("Saved Dates") {
                    SavedListView { date in
                        viewModel.jumpToDate(date, dataController: dataController)
                    }
                }
            case .settings:
                panel("Settings") {
                    SettingsPanel()
                }
            case .planets:
                // `PlanetDetailView` brings its own title and close button.
                PlanetDetailView(
                    selectedDate: viewModel.dateBinding(dataController: dataController),
                    theme: theme,
                    onClose: { viewModel.controlPresentationState = .none },
                    modelHeightFraction: 0.45,
                    // Runs the tint under the camera and status column at the side.
                    gradientIgnoredSafeAreaEdges: .horizontal
                )
                .presentationSizing(.page)
            case .none:
                EmptyView()
            }
        }
    }

    private func panel(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        NavigationStack {
            content()
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") {
                            viewModel.controlPresentationState = .none
                        }
                    }
                }
        }
        .presentationPlacement(.trailing)
    }
}

extension View {
    @available(iOS 27.1, *)
    func duoSheets(viewModel: ContentViewModel, theme: ThemeColors) -> some View {
        modifier(DuoSheetsModifier(viewModel: viewModel, theme: theme))
    }
}
#endif
