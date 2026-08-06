//
//  DefaultAppUpdateConfig.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 05/03/2025.
//

import Foundation

public struct DefaultAppUpdateConfig: UpdateConfig {
    public let checkInterval: TimeInterval
    public let useOverlay: Bool

    public init() {
        #if BETA || DEV
        self.init(checkInterval: 2 * 60, useOverlay: true)
        #else
        self.init(checkInterval: 3 * 24 * 60 * 60, useOverlay: true)
        #endif
    }

    public init(
        checkInterval: TimeInterval,
        useOverlay: Bool = true
    ) {
        self.checkInterval = checkInterval
        self.useOverlay = useOverlay
    }
}
