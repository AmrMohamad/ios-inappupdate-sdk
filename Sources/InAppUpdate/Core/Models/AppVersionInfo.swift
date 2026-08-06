//
//  AppVersionInfo.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 04/03/2025.
//

public struct AppVersionInfo: Equatable, Sendable {
    public let current: String
    public let store: String
    public let appId: String

    public init(current: String, store: String, appId: String) {
        self.current = current
        self.store = store
        self.appId = appId
    }
}
