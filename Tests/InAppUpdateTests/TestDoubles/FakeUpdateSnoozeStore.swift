//
//  FakeUpdateSnoozeStore.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation
@testable import InAppUpdate

final class FakeUpdateSnoozeStore: UpdateSnoozeStore {
    private var storage: [String: Date] = [:]
    private(set) var removedKeys: [String] = []

    func date(forKey key: String) -> Date? {
        storage[key]
    }

    func setDate(_ date: Date, forKey key: String) {
        storage[key] = date
    }

    func removeValue(forKey key: String) {
        storage.removeValue(forKey: key)
        removedKeys.append(key)
    }
}
