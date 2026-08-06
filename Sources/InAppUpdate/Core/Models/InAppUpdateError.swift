//
//  InAppUpdateError.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation

public enum InAppUpdateError: Error, Equatable, LocalizedError {
    case invalidURL
    case invalidHTTPResponse
    case unexpectedStatusCode(Int)
    case emptyResponseData
    case invalidResponseFormat
    case missingStoreVersion
    case missingTrackID
    case missingInstalledVersion

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Unable to construct a valid App Store lookup URL."
        case .invalidHTTPResponse:
            return "The App Store lookup response was not a valid HTTP response."
        case .unexpectedStatusCode(let statusCode):
            return "Unexpected App Store lookup status code: \(statusCode)."
        case .emptyResponseData:
            return "The App Store lookup response did not contain any data."
        case .invalidResponseFormat:
            return "The App Store lookup response format was invalid."
        case .missingStoreVersion:
            return "The App Store lookup response did not include a store version."
        case .missingTrackID:
            return "The App Store lookup response did not include a track ID."
        case .missingInstalledVersion:
            return "The installed application version could not be determined."
        }
    }
}
