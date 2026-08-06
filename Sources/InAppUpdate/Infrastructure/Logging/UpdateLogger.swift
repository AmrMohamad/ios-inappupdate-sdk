//
//  UpdateLogger.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation
import OSLog

protocol UpdateLogger {
    func info(_ message: String)
    func error(_ message: String)
}

struct OSLogUpdateLogger: UpdateLogger {
    private let logger = Logger(
        subsystem: "InAppUpdate",
        category: "UpdateCheck"
    )

    func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
