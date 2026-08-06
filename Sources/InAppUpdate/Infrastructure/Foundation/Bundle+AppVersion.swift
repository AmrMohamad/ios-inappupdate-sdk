//
//  Bundle+AppVersion.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/08/2026.
//

import Foundation

extension Bundle {
    var appVersionNumber: String? {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}
