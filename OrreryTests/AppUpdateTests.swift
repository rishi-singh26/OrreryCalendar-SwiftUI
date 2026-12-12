//
//  AppUpdateTests.swift
//  OrreryTests
//
//  Version comparison, the App Store lookup, and when an update is offered.
//

import Testing
import Foundation
@testable import Orrery

struct AppVersionTests {
    @Test(arguments: [
        ("2026.1", "2026.2"),
        ("2026.9", "2026.10"),
        ("2026.1", "2026.1.1"),
        ("2026.9.9", "2027"),
    ])
    func ordersVersions(older: String, newer: String) throws {
        let older = try #require(AppVersion(older))
        let newer = try #require(AppVersion(newer))
        #expect(older < newer)
        #expect(!(newer < older))
    }

    @Test func missingComponentsAreZero() {
        #expect(AppVersion("2026.1") == AppVersion("2026.1.0"))
    }

    @Test(arguments: ["", "abc", "1.", "1..2", "1.-2", "2026.1b"])
    func rejectsMalformedVersions(string: String) {
        #expect(AppVersion(string) == nil)
    }
}

/// A fake App Store, so no test touches the network.
private func client(json: String, status: Int = 200, counter: RequestCounter? = nil) -> AppStoreClient {
    AppStoreClient { request in
        await counter?.record(request)
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        return (Data(json.utf8), response)
    }
}

private func listingJSON(version: String = "2026.2", minimumOS: String? = nil) -> String {
    let minimum = minimumOS.map { ", \"minimumOsVersion\": \"\($0)\"" } ?? ""
    return """
    {"resultCount": 1, "results": [{"version": "\(version)", "trackId": 42\(minimum)}]}
    """
}

private actor RequestCounter {
    private(set) var requests: [URLRequest] = []
    func record(_ request: URLRequest) { requests.append(request) }
}

struct AppStoreClientTests {
    @Test func requestsTheBundleIDWithoutUsingTheCache() async throws {
        let counter = RequestCounter()
        _ = try await client(json: listingJSON(), counter: counter).lookup(bundleID: "in.example.app")
        let request = try #require(await counter.requests.first)
        #expect(request.url?.absoluteString == "https://itunes.apple.com/lookup?bundleId=in.example.app")
        #expect(request.cachePolicy == .reloadIgnoringLocalCacheData)
    }

    @Test func decodesAListingWithoutOptionalFields() async throws {
        let listing = try await client(json: listingJSON()).lookup(bundleID: "a")
        #expect(listing == AppStoreListing(version: "2026.2", trackId: 42, releaseNotes: nil, minimumOsVersion: nil))
    }

    @Test func noResultsMeansNotListed() async throws {
        // Apple pads the empty response with blank lines.
        let listing = try await client(json: "\n\n\n{\"resultCount\": 0, \"results\": []}\n\n").lookup(bundleID: "a")
        #expect(listing == nil)
    }

    @Test func throwsOnBadStatusOrBody() async {
        await #expect(throws: URLError.self) {
            _ = try await client(json: listingJSON(), status: 503).lookup(bundleID: "a")
        }
        await #expect(throws: DecodingError.self) {
            _ = try await client(json: "<html>").lookup(bundleID: "a")
        }
    }
}

@MainActor
struct AppUpdateControllerTests {
    private final class Clock {
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    }

    private let defaults: UserDefaults
    private let clock = Clock()

    init() {
        let suite = "AppUpdateTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
    }

    private func controller(
        _ client: AppStoreClient,
        currentVersion: String = "2026.1",
        osVersion: String? = "26.0"
    ) -> AppUpdateController {
        AppUpdateController(
            client: client,
            bundleID: "in.example.app",
            currentVersion: currentVersion,
            defaults: defaults,
            now: { [clock] in clock.now },
            osVersion: osVersion.flatMap(AppVersion.init)
        )
    }

    /// Runs the launch check of a fresh controller, as a new app launch would.
    private func launch(store json: String = listingJSON()) async -> AppUpdateController {
        let controller = controller(client(json: json))
        await controller.startAutomaticCheck()?.value
        return controller
    }

    @Test func offersANewerVersion() async throws {
        let update = try #require(await launch().pendingUpdate)
        #expect(update.availableVersion == "2026.2")
        #expect(update.currentVersion == "2026.1")
        #expect(update.storeURL.absoluteString.hasSuffix("apps.apple.com/app/id42"))
    }

    @Test(arguments: ["2026.1", "2026.1.0", "2025.9"])
    func ignoresVersionsThatAreNotNewer(version: String) async throws {
        let controller = controller(client(json: listingJSON(version: version)))
        #expect(try await controller.check() == .upToDate)
    }

    @Test func reportsAMissingListing() async throws {
        let controller = controller(client(json: "{\"resultCount\": 0, \"results\": []}"))
        #expect(try await controller.check() == .notListed)
        await controller.startAutomaticCheck()?.value
        #expect(controller.pendingUpdate == nil)
    }

    @Test func skipsVersionsTheDeviceCannotInstall() async throws {
        let store = client(json: listingJSON(minimumOS: "27.0"))
        #expect(try await controller(store, osVersion: "26.5").check() == .upToDate)
        #expect(try await controller(store, osVersion: "27.0").check() != .upToDate)
        // `nil` is macOS, where the listing's iOS minimum doesn't apply.
        #expect(try await controller(store, osVersion: nil).check() != .upToDate)
    }

    @Test func failureIsSilent() async {
        let controller = controller(client(json: "<html>", status: 500))
        await controller.startAutomaticCheck()?.value
        #expect(controller.pendingUpdate == nil)
    }

    @Test func checksOncePerLaunch() async {
        let counter = RequestCounter()
        let controller = controller(client(json: listingJSON(), counter: counter))
        await controller.startAutomaticCheck()?.value
        #expect(controller.startAutomaticCheck() == nil)
        #expect(await counter.requests.count == 1)
    }

    @Test(arguments: [false, true])
    func turningTheSettingOffStopsTheLaunchCheckOnly(storedAsString: Bool) async throws {
        // A launch argument arrives as the string "NO".
        if storedAsString {
            defaults.set("NO", forKey: AppStorageKeys.autoUpdateCheck)
        } else {
            defaults.set(false, forKey: AppStorageKeys.autoUpdateCheck)
        }
        let counter = RequestCounter()
        let controller = controller(client(json: listingJSON(), counter: counter))
        #expect(controller.startAutomaticCheck() == nil)
        #expect(await counter.requests.isEmpty)
        #expect(try await controller.check() != .upToDate)
    }

    @Test func dismissingSnoozesThatVersionForThreeDays() async throws {
        let first = await launch()
        first.dismiss(try #require(first.pendingUpdate))
        #expect(first.pendingUpdate == nil)

        clock.now += AppUpdateController.snoozeInterval - 1
        #expect(await launch().pendingUpdate == nil)

        clock.now += 1
        #expect(await launch().pendingUpdate != nil)
    }

    @Test func aNewerVersionIgnoresTheSnooze() async throws {
        let first = await launch()
        first.dismiss(try #require(first.pendingUpdate))
        #expect(await launch(store: listingJSON(version: "2026.3")).pendingUpdate?.availableVersion == "2026.3")
    }

    @Test func movingTheClockBackDoesNotStretchTheSnooze() async throws {
        let first = await launch()
        first.dismiss(try #require(first.pendingUpdate))
        clock.now -= 60
        #expect(await launch().pendingUpdate != nil)
    }

    @Test func onlyOneWindowPresents() async throws {
        let controller = await launch()
        let (first, second) = (UUID(), UUID())
        controller.claimPresentation(first)
        controller.claimPresentation(second)
        #expect(controller.presenterID == first)

        // Another window's release changes nothing; the presenter's hands it over.
        controller.releasePresentation(second)
        #expect(controller.presenterID == first)
        controller.releasePresentation(first)
        controller.claimPresentation(second)
        #expect(controller.presenterID == second)

        controller.dismiss(try #require(controller.pendingUpdate))
        #expect(controller.presenterID == nil)
        controller.claimPresentation(first)
        #expect(controller.presenterID == nil)
    }
}
