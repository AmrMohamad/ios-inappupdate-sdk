//
//  UpdateConfig.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/03/2025.
//

import Foundation

public protocol UpdateConfig {
    var checkInterval: TimeInterval { get }
    var useOverlay: Bool { get }
}
