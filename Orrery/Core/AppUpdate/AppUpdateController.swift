//
//  AppUpdateController.swift
//  Orrery
//
//  Decides whether a newer version is worth offering, and which window offers it.
//

import Foundation
import Observation
import OSLog

/// A newer version on the App Store.
struct AppUpdate: Identifiable, Equatable {
    var id: String { availableVersion }
    let currentVersion: String
    let availableVersion: String
    let releaseNotes: String?
    let storeURL: URL
}

enum AppUpdateCheckResult: Equatable {
    case updateAvailable(AppUpdate)
    /// Nothing newer that this device can install.
    case upToDate
    case notListed
}

@MainActor
@Observable
final class AppUpdateController {
    static let shared = AppUpdateController(client: defaultClient)

    /// How long "Not Now" hides the same version from the automatic check.
    static let snoozeInterval: TimeInterval = 3 * 24 * 60 * 60

    /// The update the automatic check found and the user hasn't dismissed yet.
    private(set) var pendingUpdate: AppUpdate?
    /// The one window presenting `pendingUpdate`, so several windows don't each show it.
    private(set) var presenterID: UUID?

    let currentVersion: String?

    @ObservationIgnored private var hasStartedAutomaticCheck = false
    private let client: AppStoreClient
    private let bundleID: String?
    private let defaults: UserDefaults
    private let now: () -> Date
    /// Compared with the listing's minimum OS. `nil` skips the comparison.
    private let osVersion: AppVersion?

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Orrery", category: "AppUpdate")

    init(
        client: AppStoreClient,
        bundleID: String? = Bundle.main.bundleIdentifier,
        currentVersion: String? = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
        defaults: UserDefaults = .standard,
        now: @escaping () -> Date = { Date() },
        osVersion: AppVersion? = AppUpdateController.deviceOSVersion
    ) {
        self.client = client
        self.bundleID = bundleID
        self.currentVersion = currentVersion
        self.defaults = defaults
        self.now = now
        self.osVersion = osVersion
    }

    /// Asks the App Store now, ignoring the automatic-check setting and any snooze.
    func check() async throws -> AppUpdateCheckResult {
        guard let bundleID, let currentVersion, let current = AppVersion(currentVersion),
              let listing = try await client.lookup(bundleID: bundleID) else {
            return .notListed
        }
        guard let available = AppVersion(listing.version), current < available, canInstall(listing),
              let storeURL = Self.storeURL(trackID: listing.trackId) else {
            return .upToDate
        }
        return .updateAvailable(AppUpdate(
            currentVersion: currentVersion,
            availableVersion: listing.version,
            releaseNotes: listing.releaseNotes,
            storeURL: storeURL
        ))
    }

    /// The launch check: runs at most once per launch, and only sets `pendingUpdate` if the
    /// setting is on and the version isn't snoozed. Failures are only logged. The task is
    /// owned here rather than by a view, so closing a window can't cancel it. Returned so
    /// tests can await it.
    @discardableResult
    func startAutomaticCheck() -> Task<Void, Never>? {
        guard !hasStartedAutomaticCheck else { return nil }
        hasStartedAutomaticCheck = true
        guard isAutomaticCheckEnabled else { return nil }
        return Task {
            do {
                // The setting is read again: it may have been turned off during the request.
                guard case .updateAvailable(let update) = try await check(),
                      isAutomaticCheckEnabled, !isSnoozed(update) else { return }
                pendingUpdate = update
            } catch {
                Self.logger.error("Update check failed: \(error)")
            }
        }
    }

    func claimPresentation(_ id: UUID) {
        guard pendingUpdate != nil, presenterID == nil else { return }
        presenterID = id
    }

    func releasePresentation(_ id: UUID) {
        if presenterID == id { presenterID = nil }
    }

    /// Call when the user closes the prompt, however they close it.
    func dismiss(_ update: AppUpdate) {
        defaults.set(update.availableVersion, forKey: AppStorageKeys.dismissedUpdateVersion)
        defaults.set(now(), forKey: AppStorageKeys.dismissedUpdateDate)
        if pendingUpdate?.availableVersion == update.availableVersion {
            pendingUpdate = nil
            presenterID = nil
        }
    }

    private var isAutomaticCheckEnabled: Bool {
        // `bool(forKey:)` rather than a cast, so a launch argument ("NO") is understood.
        defaults.object(forKey: AppStorageKeys.autoUpdateCheck) == nil
            || defaults.bool(forKey: AppStorageKeys.autoUpdateCheck)
    }

    private func isSnoozed(_ update: AppUpdate) -> Bool {
        guard defaults.string(forKey: AppStorageKeys.dismissedUpdateVersion) == update.availableVersion,
              let date = defaults.object(forKey: AppStorageKeys.dismissedUpdateDate) as? Date else {
            return false
        }
        // A negative interval means the clock was moved back; don't stretch the snooze.
        return (0..<Self.snoozeInterval).contains(now().timeIntervalSince(date))
    }

    private func canInstall(_ listing: AppStoreListing) -> Bool {
        guard let osVersion, let minimum = listing.minimumOsVersion.flatMap(AppVersion.init) else { return true }
        return osVersion >= minimum
    }

    private static func storeURL(trackID: Int) -> URL? {
#if os(macOS)
        // Opens the Mac App Store directly instead of going through the browser.
        URL(string: "macappstore://apps.apple.com/app/id\(trackID)")
#else
        URL(string: "https://apps.apple.com/app/id\(trackID)")
#endif
    }

    /// `nil` on macOS: a listing shared with iOS only reports the iOS minimum, which says
    /// nothing about which Macs can install the update.
    nonisolated static var deviceOSVersion: AppVersion? {
#if os(macOS)
        nil
#else
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return AppVersion("\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)")
#endif
    }

    private static var defaultClient: AppStoreClient {
#if DEBUG
        // Launch argument `-simulateAppUpdateAfter <seconds>`.
        if UserDefaults.standard.object(forKey: "simulateAppUpdateAfter") != nil {
            return .simulatingUpdate(after: UserDefaults.standard.double(forKey: "simulateAppUpdateAfter"))
        }
#endif
        return AppStoreClient()
    }
}
