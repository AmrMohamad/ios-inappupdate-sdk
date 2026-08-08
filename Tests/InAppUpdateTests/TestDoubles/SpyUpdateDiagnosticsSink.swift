//
//  SpyUpdateDiagnosticsSink.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 08/08/2026.
//

import Foundation
@testable import InAppUpdate

final class SpyUpdateDiagnosticsSink: UpdateDiagnosticsSink {
    private let lock = NSLock()
    private var recordedEvents: [UpdateDiagnosticEvent] = []

    var events: [UpdateDiagnosticEvent] {
        lock.lock()
        defer { lock.unlock() }
        return recordedEvents
    }

    func record(_ event: UpdateDiagnosticEvent) {
        lock.lock()
        defer { lock.unlock() }
        recordedEvents.append(event)
    }
}
