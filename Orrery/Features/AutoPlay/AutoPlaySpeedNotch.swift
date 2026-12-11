//
//  AutoPlaySpeedNotch.swift
//  Orrery
//
//  The Auto Play speed control docked in a wedged notch, trailing edge by default. Shared
//  by `SmallScreenView`, `LargeScreenView` and the iPhone Duo layout. Placement (padding/frame/offset) is left to
//  each caller since it differs per layout.
//

import SwiftUI

struct AutoPlaySpeedNotch: View {
    /// Persisted speed (`AppStorageKeys.autoPlayRate`), owned by the caller — same
    /// reasoning as `MoonSizeScrubberNotch.scrub`.
    @Binding var rate: AutoPlayRate
    /// Whether the notch is shown (animated; see `ScrubberNotchContainer`).
    var isPresented: Bool = true
    /// The side the notch is docked to.
    var side: HorizontalEdge = .trailing
    
    var body: some View {
        ScrubberNotchContainer(side: side, isPresented: isPresented) {
            VerticalGlassSegmentedControl(
                options: AutoPlayRate.allCases,
                selection: $rate,
                title: \.shortLabel,
                accessibilityLabel: "Auto play speed",
                accessibilityValue: \.label
            )
        }
    }
}
