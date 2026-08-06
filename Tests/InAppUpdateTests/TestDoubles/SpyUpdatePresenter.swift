//
//  SpyUpdatePresenter.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation
import XCTest
@testable import InAppUpdate

@MainActor
final class SpyUpdatePresenter: UpdatePresenter {
    private(set) var presentedAppIDs: [String] = []
    private(set) var presentedStyles: [AppUpdateViewType] = []
    private(set) var showUpdateCallCount = 0
    private(set) var wasCalledOnMainThread = false
    private var pendingCompletion: (@MainActor (UpdatePresentationOutcome) -> Void)?

    var presentationExpectation: XCTestExpectation?

    var hasPendingPresentation: Bool {
        pendingCompletion != nil
    }

    func showUpdate(
        for appId: String,
        in style: AppUpdateViewType,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        showUpdateCallCount += 1
        wasCalledOnMainThread = Thread.isMainThread
        presentedAppIDs.append(appId)
        presentedStyles.append(style)
        pendingCompletion = completion
        presentationExpectation?.fulfill()
    }

    func complete(with outcome: UpdatePresentationOutcome) {
        pendingCompletion?(outcome)
    }

    func clearPendingCompletion() {
        pendingCompletion = nil
    }
}
