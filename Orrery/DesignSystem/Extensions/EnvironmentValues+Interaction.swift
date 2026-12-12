//
//  EnvironmentValues+Interaction.swift
//  Orrery
//

import SwiftUI

/// Wraps the handler closure so the environment can compare values (closures aren't
/// `Equatable`, which would invalidate every reader on each update). Two handlers are
/// equal when they belong to the same `owner`.
struct UserInteractionHandler: Equatable {
    private let ownerID: ObjectIdentifier?
    private let action: () -> Void
    
    static let none = UserInteractionHandler(ownerID: nil, action: {})
    
    init(owner: AnyObject, action: @escaping () -> Void) {
        self.init(ownerID: ObjectIdentifier(owner), action: action)
    }
    
    private init(ownerID: ObjectIdentifier?, action: @escaping () -> Void) {
        self.ownerID = ownerID
        self.action = action
    }
    
    func callAsFunction() { action() }
    
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.ownerID == rhs.ownerID }
}

extension EnvironmentValues {
    /// Called whenever the user taps a button or changes a setting-style control.
    /// The home layouts install a handler that pauses Auto Play (when the user has
    /// that setting on); everywhere else it's a no-op.
    @Entry var userInteractionHandler: UserInteractionHandler = .none
}

private struct SettingChangeFeedbackModifier<Value: Equatable>: ViewModifier {
    @Environment(\.userInteractionHandler) private var userInteractionHandler
    let value: Value
    let pausesAutoPlay: Bool
    
    func body(content: Content) -> some View {
        content
            .clickHapticTick(value)
            .onChange(of: value) {
                if pausesAutoPlay { userInteractionHandler() }
            }
    }
}

extension View {
    /// Haptic (gated by the Haptic Feedback setting; not on macOS) whenever `value`
    /// changes, plus an optional Auto Play pause. For Toggles, Pickers and DatePickers.
    func settingChangeFeedback<Value: Equatable>(_ value: Value, pausesAutoPlay: Bool = true) -> some View {
        modifier(SettingChangeFeedbackModifier(value: value, pausesAutoPlay: pausesAutoPlay))
    }
}
