//
//  DuoPanel.swift
//  Orrery
//
//  `DuoScreenView`'s planet details, saved dates and settings, set up like `SmallScreenView`'s
//  panels: the timeline's glass card grows to cover the screen up to the toolbar, and shrinks
//  back when closed by its X button. It isn't a sheet, which the system won't make full width.
//  On the inner display, saved dates and settings take only the trailing side.
//

#if os(iOS)
import SwiftUI

extension ControlPresentationState {
    /// Whether `DuoScreenView` shows this in `DuoPanel`. The date picker is a popover on
    /// its toolbar button instead, in `DuoToolbar`.
    var isDuoPanel: Bool {
        switch self {
        case .planets, .savedItems, .settings: true
        case .none, .datePicker: false
        }
    }
}

@available(iOS 27.1, *)
struct DuoPanel: View {
    @Environment(DataController.self) private var dataController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let viewModel: ContentViewModel
    let theme: ThemeColors
    let colorScheme: ColorScheme
    /// The timeline card's global frame.
    let sourceFrame: CGRect
    /// Narrows the card and docks it on the trailing side. `nil` covers the whole width.
    let width: CGFloat?

    private let outerPadding: CGFloat = 6
    /// Follows the display's own corners, inset by `outerPadding`, so it fits both displays.
    /// Uniform, so the corners away from the screen's edges match the ones at them.
    private let panelShape = ConcentricRectangle(corners: .concentric(minimum: 24), isUniform: true)

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let fullFrame = CGRect(origin: .zero, size: proxy.size).insetBy(dx: outerPadding, dy: outerPadding)
            let cardWidth = min(width ?? fullFrame.width, fullFrame.width)
            let cardFrame = CGRect(x: fullFrame.maxX - cardWidth, y: fullFrame.minY, width: cardWidth, height: fullFrame.height)

            // Captured so the card keeps its content while it shrinks away.
            let state = viewModel.controlPresentationState

            ZStack {
                if state.isDuoPanel {
                    // One card for all three, so switching between them only swaps its content.
                    ZStack {
                        content(for: state)
                    }
                    .glassOrSurface(glass: .tinted(ThemeColors.controlsBarTint), in: panelShape)
                    .clipShape(panelShape)
                    // With Reduce Motion there's no growing, so the placement is fixed.
                    .modifier(CardPlacement(frame: reduceMotion ? cardFrame : nil, isShown: true))
                    .transition(
                        reduceMotion
                        ? viewModel.effectiveTransition(reduceMotion: true)
                        : .modifier(
                            active: CardPlacement(frame: sourceFrame.offsetBy(dx: -origin.x, dy: -origin.y), isShown: false),
                            identity: CardPlacement(frame: cardFrame, isShown: true)
                        )
                    )
                }
            }
        }
        // Only the bottom: the other safe area edges keep it clear of the toolbar.
        .ignoresSafeArea(edges: .bottom)
    }

    @ViewBuilder
    private func content(for state: ControlPresentationState) -> some View {
        switch state {
        case .planets:
            PlanetDetailView(
                selectedDate: viewModel.dateBinding(dataController: dataController),
                theme: theme,
                onClose: close,
                modelHeightFraction: 0.45,
                isOnGlass: true
            )
            .transition(viewModel.effectiveTransition(reduceMotion: reduceMotion))
        case .savedItems:
            chrome {
                SavedListView { date in
                    viewModel.jumpToDate(date, dataController: dataController)
                    close()
                }
                .scrollContentBackground(.hidden)
            }
        case .settings:
            chrome {
                SettingsPanel()
                    .scrollContentBackground(.hidden)
            }
        case .none, .datePicker:
            EmptyView()
        }
    }

    private func chrome(@ViewBuilder content: @escaping () -> some View) -> some View {
        SmallScreenPanelChrome(
            colorScheme: colorScheme,
            transition: viewModel.effectiveTransition(reduceMotion: reduceMotion),
            onClose: close,
            content: {
                content()
                    // Set on both sides: here the system drops the lists' trailing margin.
                    .contentMargins(.horizontal, 16, for: .scrollContent)
            }
        )
    }

    private func close() {
        withAnimation(viewModel.effectiveAnimation(reduceMotion: reduceMotion)) {
            viewModel.controlPresentationState = .none
        }
    }
}

/// Puts the card at `frame`, blurred and faded out unless `isShown`. A `nil` frame leaves
/// it where its container puts it.
private struct CardPlacement: ViewModifier {
    let frame: CGRect?
    let isShown: Bool

    func body(content: Content) -> some View {
        if let frame {
            content
                // Lays the card's contents out with it while it resizes, not ahead of it.
                .geometryGroup()
                .blur(radius: isShown ? 0 : 10)
                .opacity(isShown ? 1 : 0)
                .frame(width: frame.width, height: frame.height)
                .position(x: frame.midX, y: frame.midY)
        } else {
            content
        }
    }
}
#endif
