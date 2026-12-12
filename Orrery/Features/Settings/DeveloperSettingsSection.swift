//
//  DeveloperSettingsSection.swift
//  Orrery
//
//  The "Developer" section of `SettingsPanel`, in debug builds only.
//

#if DEBUG
import SwiftUI

struct DeveloperSettingsSection: View {
    @State private var showNotificationTest = false
    
    var body: some View {
        Section {
            Button("Notification Test") {
                showNotificationTest = true
            }
            .sheet(isPresented: $showNotificationTest) {
                NotificationTestView()
            }
        } header: {
            Text("Developer")
        } footer: {
            Text("Launch sample in-app notifications and toasts.")
        }
    }
}
#endif
