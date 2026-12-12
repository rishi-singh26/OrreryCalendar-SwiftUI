//
//  AppButton.swift
//  Orrery
//
//  A `Button` that gives haptic feedback (gated by the Haptic Feedback setting; not
//  on macOS, where the click is already felt) and reports a user interaction, which
//  pauses Auto Play when the user has that setting on. Use it instead of `Button`
//  everywhere in the app.
//

import SwiftUI

struct AppButton<Label: View>: View {
    @Environment(\.userInteractionHandler) private var userInteractionHandler
    @State private var tapCount = 0
    
    let role: ButtonRole?
    /// `false` for the buttons that control Auto Play itself.
    let pausesAutoPlay: Bool
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    
    init(
        role: ButtonRole? = nil,
        pausesAutoPlay: Bool = true,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.role = role
        self.pausesAutoPlay = pausesAutoPlay
        self.action = action
        self.label = label
    }
    
    var body: some View {
        Button(role: role) {
            tapCount += 1
            // Pause first, so the action's own date change finds Auto Play already stopped.
            if pausesAutoPlay { userInteractionHandler() }
            action()
        } label: {
            label()
        }
        .clickHapticTick(tapCount)
    }
}

extension AppButton where Label == SwiftUI.Label<Text, Image> {
    init(
        _ title: String,
        systemImage: String,
        role: ButtonRole? = nil,
        pausesAutoPlay: Bool = true,
        action: @escaping () -> Void
    ) {
        self.init(role: role, pausesAutoPlay: pausesAutoPlay, action: action) {
            SwiftUI.Label(title, systemImage: systemImage)
        }
    }
}

extension AppButton where Label == Text {
    init(
        _ title: String,
        role: ButtonRole? = nil,
        pausesAutoPlay: Bool = true,
        action: @escaping () -> Void
    ) {
        self.init(role: role, pausesAutoPlay: pausesAutoPlay, action: action) {
            Text(title)
        }
    }
}
