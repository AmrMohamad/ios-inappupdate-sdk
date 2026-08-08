//
//  StoreKitWindowManagerTests.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 08/08/2026.
//

import XCTest
@testable import InAppUpdate

@MainActor
final class StoreKitWindowManagerTests: XCTestCase {
    func testDiagnosticsSinkReceivesNoActiveSceneFailure() async {
        let diagnosticsSink = SpyUpdateDiagnosticsSink()
        let manager = StoreKitWindowManager(
            logger: OSLogUpdateLogger(diagnosticsSink: diagnosticsSink),
            activeWindowSceneProvider: { nil }
        )
        let expectation = expectation(description: "presentation fails")

        manager.showOverlay(appId: "1234567890", completion: { outcome in
            XCTAssertEqual(outcome, .failed)
            expectation.fulfill()
        })

        await fulfillment(of: [expectation], timeout: 1)
        XCTAssertEqual(
            diagnosticsSink.events,
            [
                UpdateDiagnosticEvent(
                    severity: .error,
                    message: "SKOverlay Failed: No active window scene"
                )
            ]
        )
    }
}
