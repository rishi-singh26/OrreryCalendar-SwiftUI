//
//  PhoneRootView.swift
//  Orrery
//
//  Picks the iPhone layout: `DuoScreenView` on a device with a hinge, otherwise
//  `SmallScreenView`.
//

#if os(iOS)
import SwiftUI

@available(iOS 27.1, *)
struct PhoneRootView: View {
    /// Latches on the first hinge report and never goes back, so opening or closing the
    /// device can't swap the root view and discard the selected date or an open sheet.
    @State private var hasHinge = false

    var body: some View {
        Group {
            if hasHinge {
                DuoScreenView()
            } else {
                SmallScreenView()
            }
        }
        // Only used to tell the two kinds of iPhone apart. Layout follows the fold through
        // `ArrangementView`, not the hinge's status or angle.
        .onHingeChange { _, context in
            if context.hinge != nil { hasHinge = true }
        }
    }
}
#endif
