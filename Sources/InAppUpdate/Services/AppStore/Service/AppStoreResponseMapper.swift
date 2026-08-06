//
//  AppStoreResponseMapper.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 10/06/2025.
//

import Foundation

struct AppStoreResponseMapper {
    private let currentVersion: () -> String?

    init(
        currentVersion: @escaping () -> String? = {
            Bundle.main.appVersionNumber
        }
    ) {
        self.currentVersion = currentVersion
    }

    func parse(_ data: Data) throws -> AppVersionInfo {
        let response: LookupResponse
        do {
            response = try JSONDecoder().decode(LookupResponse.self, from: data)
        } catch {
            throw InAppUpdateError.invalidResponseFormat
        }

        guard let appInfo = response.results.first else {
            throw InAppUpdateError.invalidResponseFormat
        }

        guard !appInfo.version.isEmpty else {
            throw InAppUpdateError.missingStoreVersion
        }

        guard appInfo.trackId > 0 else {
            throw InAppUpdateError.missingTrackID
        }

        guard let installedVersion = currentVersion(), !installedVersion.isEmpty else {
            throw InAppUpdateError.missingInstalledVersion
        }

        return AppVersionInfo(
            current: installedVersion,
            store: appInfo.version,
            appId: String(appInfo.trackId)
        )
    }
}

private struct LookupResponse: Decodable {
    let results: [LookupResult]
}

private struct LookupResult: Decodable {
    let version: String
    let trackId: Int
}
