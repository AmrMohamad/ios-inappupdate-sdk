//
//  SpyUpdateLogger.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation
@testable import InAppUpdate

final class SpyUpdateLogger: UpdateLogger {
    private(set) var infoMessages: [String] = []
    private(set) var errorMessages: [String] = []

    func info(_ message: String) {
        infoMessages.append(message)
    }

    func error(_ message: String) {
        errorMessages.append(message)
    }
}
