//
//  UpdateDiagnosticsSink.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 08/08/2026.
//

/// The severity assigned to a package diagnostic event.
public enum UpdateDiagnosticSeverity: Sendable, Equatable {
    case info
    case error
}

/// A diagnostic event emitted while the package checks for or presents an update.
public struct UpdateDiagnosticEvent: Sendable, Equatable {
    public let severity: UpdateDiagnosticSeverity
    public let message: String

    public init(severity: UpdateDiagnosticSeverity, message: String) {
        self.severity = severity
        self.message = message
    }
}

/// Receives package diagnostics for forwarding to a host application's logging system.
///
/// The package may invoke this method synchronously from the main actor or from a
/// background URLSession callback queue. Implementations must be thread-safe, return
/// quickly, and marshal events onto any queue required by their logging system.
public protocol UpdateDiagnosticsSink {
    func record(_ event: UpdateDiagnosticEvent)
}
