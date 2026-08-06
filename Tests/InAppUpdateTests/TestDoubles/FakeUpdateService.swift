//
//  FakeUpdateService.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation
@testable import InAppUpdate

final class FakeUpdateService: UpdateService {
    private(set) var checkVersionCallCount = 0
    var result: Result<AppVersionInfo, Error> = .failure(
        NSError(domain: "FakeUpdateService", code: -1)
    )
    var shouldDeferCompletion = false
    var callbackQueue: DispatchQueue?
    private var pendingCompletion: ((Result<AppVersionInfo, Error>) -> Void)?

    func checkVersion(completion: @escaping (Result<AppVersionInfo, Error>) -> Void) {
        checkVersionCallCount += 1

        if shouldDeferCompletion {
            pendingCompletion = completion
            return
        }

        deliver(result, using: completion)
    }

    func completePending() {
        guard let pendingCompletion else { return }
        self.pendingCompletion = nil
        deliver(result, using: pendingCompletion)
    }

    private func deliver(
        _ result: Result<AppVersionInfo, Error>,
        using completion: @escaping (Result<AppVersionInfo, Error>) -> Void
    ) {
        if let callbackQueue {
            callbackQueue.async {
                completion(result)
            }
        } else {
            completion(result)
        }
    }
}
