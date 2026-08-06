//
//  StoreKitPresenter.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 05/03/2025.
//

import Foundation
import StoreKit

@MainActor
public final class StoreKitPresenter: UpdatePresenter {

    private weak var inAppUpdateWindowManager = StoreKitWindowManager.shared

    public init() {}

    public func showUpdate(
        for appId: String,
        in style: AppUpdateViewType,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        switch style {
        case .fullView:
            showProductView(appId: appId, completion: completion)
        case .smallView:
            showOverlay(appId: appId, completion: completion)
        }
    }

    private func showOverlay(
        appId: String,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, let windowManager = self.inAppUpdateWindowManager else {
                completion(.failed)
                return
            }

            windowManager.showOverlay(
                appId: appId,
                completion: completion
            )
        }
    }

    private func showProductView(
        appId: String,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            guard let self, let windowManager = self.inAppUpdateWindowManager else {
                completion(.failed)
                return
            }

            windowManager.presentStoreKit(
                appId: appId,
                completion: completion
            )
        }
    }
}
