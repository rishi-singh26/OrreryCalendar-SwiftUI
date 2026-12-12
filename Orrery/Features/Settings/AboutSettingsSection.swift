//
//  AboutSettingsSection.swift
//  Orrery
//
//  The "About" section of `SettingsPanel`, which opens `AboutView`.
//

import SwiftUI

struct AboutSettingsSection: View {
#if os(macOS)
    @Environment(\.openWindow) private var openWindow
#else
    @State private var showAbout = false
#endif
    
    var body: some View {
        Section("About") {
            AppButton {
#if os(macOS)
                openWindow(id: AboutView.windowID)
#else
                showAbout = true
#endif
            } label: {
                Label("About Orrery", systemImage: "info.circle")
            }
#if os(iOS)
            .sheet(isPresented: $showAbout) {
                AboutView()
            }
#endif
        }
        .tint(.accentColor)
    }
}
