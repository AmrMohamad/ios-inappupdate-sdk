//
//  UpdateService.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/03/2025.
//

import Foundation

public protocol UpdateService {
    func checkVersion(completion: @escaping (Result<AppVersionInfo, Error>) -> Void)
}
