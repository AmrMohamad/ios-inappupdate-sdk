//
//  AppUpdateManagerTests.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import XCTest
@testable import InAppUpdate

@MainActor
final class AppUpdateManagerTests: XCTestCase {
    private let testAppStoreID = "1234567890"

    private var snoozeStore: FakeUpdateSnoozeStore!
    private var logger: SpyUpdateLogger!
    private var diagnosticsSink: SpyUpdateDiagnosticsSink!
    private var service: FakeUpdateService!
    private var presenter: SpyUpdatePresenter!
    private var manager: AppUpdateManager!

    override func setUp() {
        super.setUp()
        snoozeStore = FakeUpdateSnoozeStore()
        logger = SpyUpdateLogger()
        diagnosticsSink = SpyUpdateDiagnosticsSink()
        service = FakeUpdateService()
        presenter = SpyUpdatePresenter()
        manager = AppUpdateManager(snoozeStore: snoozeStore, logger: logger)
        manager.configureWith(
            service: service,
            presenter: presenter,
            config: DefaultAppUpdateConfig(checkInterval: 60, useOverlay: true)
        )
    }

    func testCheckBeforeConfigurationDoesNotCrashAndLogsConfigurationError() {
        let unconfiguredManager = AppUpdateManager(
            snoozeStore: FakeUpdateSnoozeStore(),
            logger: logger
        )

        unconfiguredManager.checkForUpdate()

        XCTAssertEqual(logger.errorMessages.count, 1)
        XCTAssertTrue(logger.errorMessages[0].contains("not configured"))
    }

    func testNoSnoozeDateCallsService() {
        service.result = .success(
            AppVersionInfo(current: "3.5.0", store: "3.5.0", appId: "1")
        )

        manager.checkForUpdate()

        XCTAssertEqual(service.checkVersionCallCount, 1)
    }

    func testRecentSnoozeSkipsService() {
        snoozeStore.setDate(Date(), forKey: "lastInAppUpdateSnooze")

        manager.checkForUpdate()

        XCTAssertEqual(service.checkVersionCallCount, 0)
        XCTAssertTrue(logger.infoMessages.contains { $0.contains("Update check skipped") })
    }

    func testConfiguredDiagnosticsSinkReceivesRecentSnoozeSkip() {
        configureDiagnosticsSink()
        snoozeStore.setDate(Date(), forKey: "lastInAppUpdateSnooze")

        manager.checkForUpdate()

        XCTAssertTrue(
            diagnosticsSink.events.contains {
                $0.severity == .info && $0.message.contains("Update check skipped")
            }
        )
    }

    func testExpiredSnoozeCallsService() {
        let expired = Date().addingTimeInterval(-120)
        snoozeStore.setDate(expired, forKey: "lastInAppUpdateSnooze")
        service.result = .success(
            AppVersionInfo(current: "3.5.0", store: "3.5.0", appId: "1")
        )

        manager.checkForUpdate()

        XCTAssertEqual(service.checkVersionCallCount, 1)
    }

    func testNumericVersionComparisonPresentsNewerStoreVersion() async {
        service.result = .success(
            AppVersionInfo(current: "3.9.9", store: "3.10.0", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(presenter.presentedAppIDs, [testAppStoreID])
        XCTAssertEqual(presenter.presentedStyles, [.smallView])
    }

    func testConfiguredDiagnosticsSinkReceivesVersionDecisionAndPresentationStart() async {
        configureDiagnosticsSink()
        service.result = .success(
            AppVersionInfo(current: "3.9.9", store: "3.10.0", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }
        await Task.yield()

        XCTAssertTrue(
            diagnosticsSink.events.contains {
                $0.severity == .info
                    && $0.message.contains("Update Required: Yes")
            }
        )
        XCTAssertTrue(
            diagnosticsSink.events.contains {
                $0.severity == .info
                    && $0.message.contains("Presenting update dialog")
            }
        )
    }

    func testEqualVersionDoesNotPresentAndClearsCache() async {
        snoozeStore.setDate(Date().addingTimeInterval(-120), forKey: "lastInAppUpdateSnooze")
        service.result = .success(
            AppVersionInfo(current: "3.10.0", store: "3.10.0", appId: testAppStoreID)
        )

        manager.checkForUpdate()
        await waitForServiceHandling()

        XCTAssertTrue(presenter.presentedAppIDs.isEmpty)
        XCTAssertEqual(snoozeStore.removedKeys, ["lastInAppUpdateSnooze"])
        XCTAssertNil(snoozeStore.date(forKey: "lastInAppUpdateSnooze"))
    }

    func testOlderStoreVersionDoesNotPresent() async {
        service.result = .success(
            AppVersionInfo(current: "3.10.0", store: "3.9.9", appId: testAppStoreID)
        )

        manager.checkForUpdate()
        await waitForServiceHandling()

        XCTAssertTrue(presenter.presentedAppIDs.isEmpty)
    }

    func testUseOverlayDefaultsToSmallView() async {
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: "42")
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(presenter.presentedStyles, [.smallView])
    }

    func testExplicitFullViewOverridesDefault() async {
        manager.setInAppUpdateView(.fullView)
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: "42")
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(presenter.presentedStyles, [.fullView])
    }

    func testUseOverlayFalseDefaultsToFullView() async {
        manager = AppUpdateManager(snoozeStore: snoozeStore, logger: logger)
        manager.configureWith(
            service: service,
            presenter: presenter,
            config: DefaultAppUpdateConfig(checkInterval: 60, useOverlay: false)
        )
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: "42")
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(presenter.presentedStyles, [.fullView])
    }

    func testServiceFailureDoesNotPresent() async {
        service.result = .failure(InAppUpdateError.invalidHTTPResponse)

        manager.checkForUpdate()
        await waitForServiceHandling()

        XCTAssertTrue(presenter.presentedAppIDs.isEmpty)
        XCTAssertFalse(logger.errorMessages.isEmpty)
    }

    func testBackgroundQueueServiceCompletionInvokesPresenterOnMainThread() async {
        let expectation = expectation(description: "presenter invoked")
        presenter.presentationExpectation = expectation
        service.callbackQueue = DispatchQueue.global(qos: .userInitiated)
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        manager.checkForUpdate()

        await fulfillment(of: [expectation], timeout: 1.0)
        XCTAssertTrue(presenter.wasCalledOnMainThread)
        XCTAssertEqual(presenter.showUpdateCallCount, 1)
    }

    func testDuplicateCheckWhileServicePendingInvokesServiceOnce() {
        service.shouldDeferCompletion = true
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        manager.checkForUpdate()
        manager.checkForUpdate()

        XCTAssertEqual(service.checkVersionCallCount, 1)
        XCTAssertTrue(
            logger.infoMessages.contains {
                $0.contains("request or presentation already in progress")
            }
        )
    }

    func testCheckWhilePresentationPendingDoesNotInvokeServiceAgain() async {
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        manager.checkForUpdate()

        XCTAssertEqual(service.checkVersionCallCount, 1)
        XCTAssertTrue(presenter.hasPendingPresentation)
        XCTAssertTrue(
            logger.infoMessages.contains {
                $0.contains("request or presentation already in progress")
            }
        )
    }

    func testServiceFailureReleasesCheckingAndAllowsNextCheck() async {
        service.result = .failure(InAppUpdateError.invalidHTTPResponse)

        manager.checkForUpdate()
        await waitForServiceHandling()

        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(service.checkVersionCallCount, 2)
        XCTAssertEqual(presenter.showUpdateCallCount, 1)
    }

    func testPresentationFailedReleasesPresentingWithoutSnoozeAndAllowsRetry() async {
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        presenter.complete(with: .failed)

        XCTAssertNil(snoozeStore.date(forKey: "lastInAppUpdateSnooze"))

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(service.checkVersionCallCount, 2)
        XCTAssertEqual(presenter.showUpdateCallCount, 2)
    }

    func testPresentationDismissedStoresSnoozeAndBlocksNextCheck() async {
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        presenter.complete(with: .dismissed)

        XCTAssertNotNil(snoozeStore.date(forKey: "lastInAppUpdateSnooze"))

        manager.checkForUpdate()

        XCTAssertEqual(service.checkVersionCallCount, 1)
        XCTAssertTrue(logger.infoMessages.contains { $0.contains("Update check skipped") })
    }

    func testPresenterCompletionIsProcessedOnce() async {
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        presenter.complete(with: .dismissed)
        let firstSnooze = snoozeStore.date(forKey: "lastInAppUpdateSnooze")
        XCTAssertNotNil(firstSnooze)

        // Accidental second completion must not rewrite snooze.
        let later = Date(timeIntervalSince1970: 1_800_000_000)
        snoozeStore.setDate(later, forKey: "lastInAppUpdateSnooze")
        presenter.complete(with: .dismissed)

        XCTAssertEqual(
            snoozeStore.date(forKey: "lastInAppUpdateSnooze"),
            later
        )
    }

    func testConfiguredDiagnosticsSinkReceivesDismissalOnceForDuplicateCompletion() async {
        configureDiagnosticsSink()
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        presenter.complete(with: .dismissed)
        presenter.complete(with: .dismissed)

        let dismissalEvents = diagnosticsSink.events.filter {
            $0.severity == .info && $0.message.contains("User dismissed update prompt")
        }
        XCTAssertEqual(dismissalEvents.count, 1)
    }

    func testPresentationAttemptPrecedesSynchronousDuplicateDismissal() async {
        let synchronousPresenter = SynchronousDismissalPresenter()
        manager.configureWith(
            service: service,
            presenter: synchronousPresenter,
            config: DefaultAppUpdateConfig(checkInterval: 60, useOverlay: true),
            diagnosticsSink: diagnosticsSink
        )
        service.result = .success(
            AppVersionInfo(current: "1.0.0", store: "1.0.1", appId: testAppStoreID)
        )

        manager.checkForUpdate()
        await waitForServiceHandling()

        let events = diagnosticsSink.events
        let dismissalEvents = events.filter {
            $0.message.contains("User dismissed update prompt")
        }

        XCTAssertEqual(dismissalEvents.count, 1)
        guard let attemptIndex = events.firstIndex(
            where: { $0.message.contains("Presenting update dialog") }
        ) else {
            return XCTFail("Missing presentation-attempt diagnostic")
        }
        guard let dismissalIndex = events.firstIndex(
            where: { $0.message.contains("User dismissed update prompt") }
        ) else {
            return XCTFail("Missing dismissal diagnostic")
        }
        XCTAssertLessThan(attemptIndex, dismissalIndex)
    }

    func testReconfiguringWithoutDiagnosticsSinkStopsForwardingToPreviousSink() {
        configureDiagnosticsSink()
        snoozeStore.setDate(Date(), forKey: "lastInAppUpdateSnooze")
        manager.checkForUpdate()
        let eventCountBeforeReconfiguration = diagnosticsSink.events.count

        manager.configureWith(
            service: service,
            presenter: presenter,
            config: DefaultAppUpdateConfig(checkInterval: 60, useOverlay: true)
        )
        manager.checkForUpdate()

        XCTAssertEqual(diagnosticsSink.events.count, eventCountBeforeReconfiguration)
        XCTAssertTrue(
            logger.infoMessages.contains { $0.contains("Update check skipped") }
        )
    }

    func testEquivalentTrailingZeroVersionsDoNotPresent() async {
        let cases: [(String, String)] = [
            ("1.0", "1.0.0"),
            ("1", "1.0.0.0"),
            ("1.0.0", "1.0"),
            ("1.0.0.0", "1")
        ]

        for (current, store) in cases {
            resetManagerFixtures()
            service.result = .success(
                AppVersionInfo(current: current, store: store, appId: testAppStoreID)
            )

            manager.checkForUpdate()
            await waitForServiceHandling()

            XCTAssertTrue(
                presenter.presentedAppIDs.isEmpty,
                "Expected no presentation for \(current) vs \(store)"
            )
        }
    }

    func testNumericComparisonStillPresentsThreePointTenOverThreePointNine() async {
        service.result = .success(
            AppVersionInfo(current: "3.9.9", store: "3.10.0", appId: testAppStoreID)
        )

        await expectPresentation {
            manager.checkForUpdate()
        }

        XCTAssertEqual(presenter.showUpdateCallCount, 1)
    }

    // MARK: - Helpers

    private func resetManagerFixtures() {
        snoozeStore = FakeUpdateSnoozeStore()
        logger = SpyUpdateLogger()
        diagnosticsSink = SpyUpdateDiagnosticsSink()
        service = FakeUpdateService()
        presenter = SpyUpdatePresenter()
        manager = AppUpdateManager(snoozeStore: snoozeStore, logger: logger)
        manager.configureWith(
            service: service,
            presenter: presenter,
            config: DefaultAppUpdateConfig(checkInterval: 60, useOverlay: true)
        )
    }

    private func configureDiagnosticsSink() {
        manager.configureWith(
            service: service,
            presenter: presenter,
            config: DefaultAppUpdateConfig(checkInterval: 60, useOverlay: true),
            diagnosticsSink: diagnosticsSink
        )
    }

    private func expectPresentation(
        _ work: () -> Void
    ) async {
        let expectation = expectation(description: "presentation")
        presenter.presentationExpectation = expectation
        work()
        await fulfillment(of: [expectation], timeout: 1.0)
    }

    private func waitForServiceHandling() async {
        // Service completion is marshalled onto the main actor via Task.
        await Task.yield()
        await Task.yield()
    }
}

@MainActor
private final class SynchronousDismissalPresenter: UpdatePresenter {
    func showUpdate(
        for appId: String,
        in style: AppUpdateViewType,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        completion(.dismissed)
        completion(.dismissed)
    }
}
