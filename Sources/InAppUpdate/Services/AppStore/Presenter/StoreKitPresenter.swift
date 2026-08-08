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

    private let inAppUpdateWindowManager: StoreKitWindowManager

    public init(diagnosticsSink: (any UpdateDiagnosticsSink)? = nil) {
        if let diagnosticsSink {
            inAppUpdateWindowManager = StoreKitWindowManager(
                diagnosticsSink: diagnosticsSink
            )
        } else {
            inAppUpdateWindowManager = StoreKitWindowManager.shared
        }
    }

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
            guard let self else {
                completion(.failed)
                return
            }

            self.inAppUpdateWindowManager.showOverlay(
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
            guard let self else {
                completion(.failed)
                return
            }

            self.inAppUpdateWindowManager.presentStoreKit(
                appId: appId,
                completion: completion
            )
        }
    }
}
