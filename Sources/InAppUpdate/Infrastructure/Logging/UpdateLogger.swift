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
    private let diagnosticsSink: (any UpdateDiagnosticsSink)?

    init(diagnosticsSink: (any UpdateDiagnosticsSink)? = nil) {
        self.diagnosticsSink = diagnosticsSink
    }

    func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
        diagnosticsSink?.record(
            UpdateDiagnosticEvent(severity: .info, message: message)
        )
    }

    func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
        diagnosticsSink?.record(
            UpdateDiagnosticEvent(severity: .error, message: message)
        )
    }
}
