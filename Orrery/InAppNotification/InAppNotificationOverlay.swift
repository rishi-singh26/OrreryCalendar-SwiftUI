//
//  InAppNotificationOverlay.swift
//  Orrery
//
//  Created by Rishi Singh on 16/10/26.
//
//  Renders `InAppNotificationManager`'s queue in its own window stacked above the host
//  window, so notifications stay visible above `.sheet()`/popover content. A ZStack inside
//  the host's view tree can't do that — a sheet presents above the whole host hierarchy.
//  iOS uses one `UIWindow` per `UIWindowScene`; macOS uses one child `NSWindow` per host
//  `NSWindow`. Both resolve the window backing *this* view (never "the first scene"), so
//  several iPad scenes / macOS windows each get their own correctly-attached overlay.
//  The platform implementations are in the `+iOS` and `+macOS` files next to this one.
//

import SwiftUI

extension EnvironmentValues {
    /// Identifies the hosting window's overlay, for notifications that must appear in the
    /// window that posted them. `nil` outside `inAppNotificationOverlay()`.
    @Entry var notificationWindowID: UUID?
}

extension View {
    /// Apply once, near the root of each window's content (the view given to `WindowGroup`).
    /// All windows mirror `InAppNotificationManager.shared`'s queue.
    func inAppNotificationOverlay() -> some View {
        modifier(InAppNotificationOverlayModifier())
    }
}
