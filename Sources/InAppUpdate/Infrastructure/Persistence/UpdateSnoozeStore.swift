//
//  UpdateSnoozeStore.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation

protocol UpdateSnoozeStore {
    func date(forKey key: String) -> Date?
    func setDate(_ date: Date, forKey key: String)
    func removeValue(forKey key: String)
}

struct UserDefaultsUpdateSnoozeStore: UpdateSnoozeStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func date(forKey key: String) -> Date? {
        defaults.object(forKey: key) as? Date
    }

    func setDate(_ date: Date, forKey key: String) {
        defaults.set(date, forKey: key)
    }

    func removeValue(forKey key: String) {
        defaults.removeObject(forKey: key)
    }
}
