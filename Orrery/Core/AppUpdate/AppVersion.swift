//
//  AppVersion.swift
//  Orrery
//

/// A dotted version number such as "2026.1" or "2026.1.2". Missing components count as
/// zero, so "2026.1" and "2026.1.0" are the same version. (A `.numeric` string comparison
/// would call the shorter one older.)
nonisolated struct AppVersion: Comparable, Sendable {
    private let components: [Int]

    /// `nil` unless `string` is one or more non-negative integers separated by dots.
    init?(_ string: String) {
        let parts = string.split(separator: ".", omittingEmptySubsequences: false)
        var numbers: [Int] = []
        for part in parts {
            guard let number = Int(part), number >= 0 else { return nil }
            numbers.append(number)
        }
        while numbers.last == 0 { numbers.removeLast() }
        components = numbers
    }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        lhs.components.lexicographicallyPrecedes(rhs.components)
    }
}
