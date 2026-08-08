//
//  StoreKitWindowManager.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 05/03/2025.
//

import UIKit
import StoreKit

@MainActor
final class StoreKitWindowManager: NSObject {
    static let shared = StoreKitWindowManager()
    private var presentationWindow: UIWindow?
    private weak var currentOverlay: SKOverlay?
    private let logger: any UpdateLogger
    private let activeWindowSceneProvider: @MainActor () -> UIWindowScene?
    private var presentationCompletion: (@MainActor (UpdatePresentationOutcome) -> Void)?

    private override init() {
        self.logger = OSLogUpdateLogger()
        self.activeWindowSceneProvider = Self.findActiveWindowScene
        super.init()
    }

    init(
        logger: any UpdateLogger,
        activeWindowSceneProvider: @escaping @MainActor () -> UIWindowScene? = StoreKitWindowManager.findActiveWindowScene
    ) {
        self.logger = logger
        self.activeWindowSceneProvider = activeWindowSceneProvider
        super.init()
    }

    init(diagnosticsSink: any UpdateDiagnosticsSink) {
        self.logger = OSLogUpdateLogger(diagnosticsSink: diagnosticsSink)
        self.activeWindowSceneProvider = Self.findActiveWindowScene
        super.init()
    }

    func presentStoreKit(
        appId: String,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        presentationCompletion = completion

        // Clean up existing window
        presentationWindow?.isHidden = true
        presentationWindow = nil

        guard let scene = activeWindowSceneProvider() else {
            logger.error("StoreKit Presentation Failed: No active window scene")
            finish(with: .failed)
            return
        }

        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert + 1  // Higher than splash screen
        let containerVC = StoreKitContainerVC()
        containerVC.modalPresentationStyle = .pageSheet
        window.rootViewController = containerVC
        window.makeKeyAndVisible()

        presentationWindow = window

        let appStoreVC = SKStoreProductViewController()
        appStoreVC.delegate = self
        appStoreVC.loadProduct(withParameters: [
            SKStoreProductParameterITunesItemIdentifier: appId
        ]) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }

                if let error {
                    self.logger.error(
                        "StoreKit product load failed: \(error.localizedDescription)"
                    )
                    self.cleanupPresentationWindow()
                    self.finish(with: .failed)
                    return
                }

                guard result else {
                    self.logger.error("StoreKit product load failed: product unavailable")
                    self.cleanupPresentationWindow()
                    self.finish(with: .failed)
                    return
                }

                appStoreVC.modalPresentationStyle = .pageSheet
                window.rootViewController?.present(appStoreVC, animated: true)
            }
        }
    }

    func showOverlay(
        appId: String,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        presentationCompletion = completion

        guard let windowScene = activeWindowSceneProvider() else {
            logger.error("SKOverlay Failed: No active window scene")
            finish(with: .failed)
            return
        }

        let config = SKOverlay.AppConfiguration(appIdentifier: appId, position: .bottomRaised)
        let overlay = SKOverlay(configuration: config)
        overlay.delegate = self
        overlay.present(in: windowScene)
        currentOverlay = overlay
    }

    private static func findActiveWindowScene() -> UIWindowScene? {
        let foregroundScenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }

        return foregroundScenes.first {
            $0.windows.contains(where: \.isKeyWindow)
        } ?? foregroundScenes.first
    }

    private func finish(with outcome: UpdatePresentationOutcome) {
        let completion = presentationCompletion
        presentationCompletion = nil
        completion?(outcome)
    }

    private func cleanupPresentationWindow() {
        presentationWindow?.isHidden = true
        presentationWindow = nil
    }
}

extension StoreKitWindowManager: SKStoreProductViewControllerDelegate {

    nonisolated func productViewControllerDidFinish(
        _ viewController: SKStoreProductViewController
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.cleanupPresentationWindow()
            self.logger.info("User manually dismissed App Store view")
            self.finish(with: .dismissed)
        }
    }
}

extension StoreKitWindowManager: SKOverlayDelegate {
    nonisolated func storeOverlayDidFinishDismissal(
        _ overlay: SKOverlay,
        transitionContext: SKOverlay.TransitionContext
    ) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.logger.info("SKOverlay dismissed by user")
            self.finish(with: .dismissed)
        }
    }

    nonisolated func storeOverlayDidFailToLoad(_ overlay: SKOverlay, error: any Error) {
        let message = error.localizedDescription
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.logger.error("StoreKit Overlay Failed: \(message)")
            self.finish(with: .failed)
        }
    }
}

// Empty container to host StoreKit presentation
final class StoreKitContainerVC: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
    }
}
