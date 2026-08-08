//
//  AppStoreService.swift
//  InAppUpdate
//
//  Created by Amr Mohamad on 04/03/2025.
//

import Foundation

public final class AppStoreService: UpdateService {
    private let appStoreID: String
    private let session: URLSession
    private let mapper: AppStoreResponseMapper
    private let logger: any UpdateLogger

    public convenience init(
        appStoreID: String,
        diagnosticsSink: (any UpdateDiagnosticsSink)? = nil
    ) {
        self.init(
            appStoreID: appStoreID,
            session: .shared,
            mapper: AppStoreResponseMapper(),
            logger: OSLogUpdateLogger(diagnosticsSink: diagnosticsSink)
        )
    }

    convenience init(
        appStoreID: String,
        session: URLSession,
        mapper: AppStoreResponseMapper,
        diagnosticsSink: any UpdateDiagnosticsSink
    ) {
        self.init(
            appStoreID: appStoreID,
            session: session,
            mapper: mapper,
            logger: OSLogUpdateLogger(diagnosticsSink: diagnosticsSink)
        )
    }

    init(
        appStoreID: String,
        session: URLSession,
        mapper: AppStoreResponseMapper,
        logger: any UpdateLogger
    ) {
        self.appStoreID = appStoreID
        self.session = session
        self.mapper = mapper
        self.logger = logger
    }

    public func checkVersion(completion: @escaping (Result<AppVersionInfo, Error>) -> Void) {
        let request: URLRequest
        do {
            request = try ItunesLookupRequest(appStoreID: appStoreID).makeURLRequest()
        } catch {
            logger.error("Failed to create App Store lookup request: \(error.localizedDescription)")
            completion(.failure(error))
            return
        }

        let lookupID = appStoreID
        let task = session.dataTask(with: request) { [logger, mapper] data, response, error in
            if let error {
                logger.error("App Store API request failed: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                let mappedError = InAppUpdateError.invalidHTTPResponse
                logger.error(mappedError.localizedDescription)
                completion(.failure(mappedError))
                return
            }

            guard (200..<300).contains(httpResponse.statusCode) else {
                let mappedError = InAppUpdateError.unexpectedStatusCode(httpResponse.statusCode)
                logger.error(mappedError.localizedDescription)
                completion(.failure(mappedError))
                return
            }

            guard let data, !data.isEmpty else {
                let mappedError = InAppUpdateError.emptyResponseData
                logger.error(mappedError.localizedDescription)
                completion(.failure(mappedError))
                return
            }

            do {
                let appVersionInfo = try mapper.parse(data)
                logger.info(
                    """
                    App Store response validated successfully
                    Current: \(appVersionInfo.current)
                    Store: \(appVersionInfo.store)
                    App ID: \(appVersionInfo.appId)
                    Lookup ID: \(lookupID)
                    """
                )
                completion(.success(appVersionInfo))
            } catch {
                logger.error(
                    """
                    App Store response parsing failed: \(error.localizedDescription)
                    Lookup ID: \(lookupID)
                    """
                )
                completion(.failure(error))
            }
        }

        task.resume()
    }
}
