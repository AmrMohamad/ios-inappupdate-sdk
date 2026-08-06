//
//  UpdatePresenter.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 06/03/2025.
//

import Foundation

@MainActor
public protocol UpdatePresenter: AnyObject {
    func showUpdate(
        for appId: String,
        in style: AppUpdateViewType,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    )
}
