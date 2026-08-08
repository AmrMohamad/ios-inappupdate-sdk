//
//  AppUpdateManager.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 04/03/2025.
//

import Foundation

@MainActor
public final class AppUpdateManager {

    private enum CacheKeys {
        static let lastInAppUpdateSnooze = "lastInAppUpdateSnooze"
    }

    public static let shared = AppUpdateManager()

    private var service: UpdateService?
    private var presenter: UpdatePresenter?
    private var config: UpdateConfig?
    private let snoozeStore: any UpdateSnoozeStore
    private let defaultLogger: any UpdateLogger
    private var logger: any UpdateLogger
    private var inAppUpdateViewType: AppUpdateViewType?
    private var isChecking = false
    private var isPresenting = false

    private var lastInAppUpdateSnooze: Date? {
        get { snoozeStore.date(forKey: CacheKeys.lastInAppUpdateSnooze) }
        set {
            if let newValue {
                snoozeStore.setDate(newValue, forKey: CacheKeys.lastInAppUpdateSnooze)
            } else {
                snoozeStore.removeValue(forKey: CacheKeys.lastInAppUpdateSnooze)
            }
        }
    }

    private convenience init() {
        self.init(
            snoozeStore: UserDefaultsUpdateSnoozeStore(),
            logger: OSLogUpdateLogger()
        )
    }

    init(
        snoozeStore: any UpdateSnoozeStore,
        logger: any UpdateLogger
    ) {
        self.snoozeStore = snoozeStore
        self.defaultLogger = logger
        self.logger = logger
    }

    public func configureWith(
        service: UpdateService,
        presenter: UpdatePresenter,
        config: UpdateConfig,
        diagnosticsSink: (any UpdateDiagnosticsSink)? = nil
    ) {
        self.service = service
        self.presenter = presenter
        self.config = config
        if let diagnosticsSink {
            logger = OSLogUpdateLogger(diagnosticsSink: diagnosticsSink)
        } else {
            logger = defaultLogger
        }
        setDefaultConfig(using: config)
    }

    public func setInAppUpdateView(_ viewType: AppUpdateViewType) {
        inAppUpdateViewType = viewType
    }

    public func checkForUpdate() {
        guard let service, let presenter, let config else {
            logger.error("In-App Update is not configured. Call configureWith(service:presenter:config:) before checkForUpdate().")
            return
        }

        guard !isChecking, !isPresenting else {
            logger.info("Update check skipped: request or presentation already in progress")
            return
        }

        guard shouldCheck(checkInterval: config.checkInterval) else {
            logger.info(
                """
                Update check skipped
                Last dismissal snooze: \(formattedDate(lastInAppUpdateSnooze) ?? "never")
                Check interval: \(config.checkInterval) seconds
                """
            )
            return
        }

        isChecking = true

        service.checkVersion { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isChecking = false
                self.handleResult(result, presenter: presenter)
            }
        }
    }

    // MARK: - Private Helpers

    private func shouldCheck(checkInterval: TimeInterval) -> Bool {
        guard let lastCheck = lastInAppUpdateSnooze else { return true }
        return Date().timeIntervalSince(lastCheck) > checkInterval
    }

    private func handleResult(
        _ result: Result<AppVersionInfo, any Error>,
        presenter: UpdatePresenter
    ) {
        switch result {
        case .success(let versionsMetaData):
            let isNewVersion = isNewVersion(
                current: versionsMetaData.current,
                store: versionsMetaData.store
            )

            logger.info(
                """
                Version Check Result:
                Current: \(versionsMetaData.current)
                Store: \(versionsMetaData.store)
                Update Required: \(isNewVersion ? "Yes" : "No")
                AppID: \(versionsMetaData.appId)
                ViewType: \(String(describing: inAppUpdateViewType))
                """
            )

            if isNewVersion {
                isPresenting = true
                logger.info(
                    "Presenting update dialog (\(inAppUpdateViewType?.rawValue ?? "default"))"
                )
                presenter.showUpdate(
                    for: versionsMetaData.appId,
                    in: inAppUpdateViewType ?? .smallView
                ) { [weak self] outcome in
                    guard let self else { return }
                    guard self.isPresenting else { return }
                    self.isPresenting = false

                    if outcome == .dismissed {
                        self.inAppUpdateSnoozed(at: Date())
                    }
                }

            } else {
                clearCache()
                logger.info("No update required - clearing cache")
            }
        case .failure(let error):
            handleError(error)
        }
    }

    private func inAppUpdateSnoozed(at date: Date) {
        lastInAppUpdateSnooze = date

        logger.info(
            """
            User dismissed update prompt
            Snoozed at: \(formattedDate(date) ?? date.description)
            """
        )
    }

    private func clearCache() {
        if lastInAppUpdateSnooze != nil {
            snoozeStore.removeValue(forKey: CacheKeys.lastInAppUpdateSnooze)
        }
    }

    private func normalizedVersion(_ version: String) -> String {
        var components = version.split(
            separator: ".",
            omittingEmptySubsequences: false
        ).map(String.init)

        while components.count > 1, components.last == "0" {
            components.removeLast()
        }

        return components.joined(separator: ".")
    }

    private func isNewVersion(current: String, store: String) -> Bool {
        normalizedVersion(store).compare(
            normalizedVersion(current),
            options: .numeric
        ) == .orderedDescending
    }

    private func handleError(_ error: Error) {
        let nsError = error as NSError
        logger.error(
            """
            In-App Update Error: \(error.localizedDescription)
            Domain: \(nsError.domain), Code: \(nsError.code)
            """
        )
    }

    private func setDefaultConfig(using config: UpdateConfig) {
        if inAppUpdateViewType == nil {
            inAppUpdateViewType = config.useOverlay ? .smallView : .fullView
        }
    }

    private func formattedDate(_ date: Date?) -> String? {
        guard let date else { return nil }
        return ISO8601DateFormatter().string(from: date)
    }
}
