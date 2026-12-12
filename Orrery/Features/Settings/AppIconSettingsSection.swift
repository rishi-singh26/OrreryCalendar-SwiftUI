//
//  AppIconSettingsSection.swift
//  Orrery
//
//  The "App Icon" section of `SettingsPanel`, on iOS and iPadOS.
//

#if os(iOS)
import SwiftUI

struct AppIconSettingsSection: View {
    @State private var showIconPicker: Bool = false
    
    var body: some View {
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
    }
}
#endif
