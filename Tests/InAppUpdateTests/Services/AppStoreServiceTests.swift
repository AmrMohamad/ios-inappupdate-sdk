//
//  AppStoreServiceTests.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import XCTest
@testable import InAppUpdate

final class AppStoreServiceTests: XCTestCase {
    private let testAppStoreID = "1234567890"

    override func tearDown() {
        URLProtocolStub.reset()
        super.tearDown()
    }

    func testCheckVersionSucceedsForValidResponse() throws {
        let fixtureURL = try XCTUnwrap(
            Bundle.module.url(forResource: "lookup-success", withExtension: "json")
        )
        let data = try Data(contentsOf: fixtureURL)
        let response = HTTPURLResponse(
            url: URL(string: "https://itunes.apple.com/lookup?id=\(testAppStoreID)")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )
        URLProtocolStub.setStub(.init(data: data, response: response, error: nil))

        let service = AppStoreService(
            appStoreID: testAppStoreID,
            session: URLProtocolStubSession.makeSession(),
            mapper: AppStoreResponseMapper(currentVersion: { "3.5.0" }),
            logger: SpyUpdateLogger()
        )

        let expectation = expectation(description: "checkVersion completes")
        var received: Result<AppVersionInfo, Error>?

        service.checkVersion { result in
            received = result
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2)

        let info = try XCTUnwrap(received?.get())
        XCTAssertEqual(info.store, "3.10.0")
        XCTAssertEqual(info.appId, testAppStoreID)

        let request = try XCTUnwrap(URLProtocolStub.requests.first)
        XCTAssertEqual(request.url?.host, "itunes.apple.com")
        XCTAssertEqual(request.url?.path, "/lookup")
        XCTAssertTrue(request.url?.query?.contains("id=\(testAppStoreID)") == true)
    }

    func testCheckVersionFailsOnTransportError() {
        let transportError = NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)
        URLProtocolStub.setStub(.init(data: nil, response: nil, error: transportError))

        let service = AppStoreService(
            appStoreID: testAppStoreID,
            session: URLProtocolStubSession.makeSession(),
            mapper: AppStoreResponseMapper(currentVersion: { "3.5.0" }),
            logger: SpyUpdateLogger()
        )

        let expectation = expectation(description: "checkVersion fails")
        var receivedError: Error?

        service.checkVersion { result in
            if case .failure(let error) = result {
                receivedError = error
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2)
        XCTAssertEqual((receivedError as NSError?)?.domain, NSURLErrorDomain)
    }

    func testCheckVersionFailsOnNon2xxStatus() {
        let response = HTTPURLResponse(
            url: URL(string: "https://itunes.apple.com/lookup?id=\(testAppStoreID)")!,
            statusCode: 500,
            httpVersion: nil,
            headerFields: nil
        )
        URLProtocolStub.setStub(.init(data: Data("{}".utf8), response: response, error: nil))

        let service = AppStoreService(
            appStoreID: testAppStoreID,
            session: URLProtocolStubSession.makeSession(),
            mapper: AppStoreResponseMapper(currentVersion: { "3.5.0" }),
            logger: SpyUpdateLogger()
        )

        let expectation = expectation(description: "checkVersion fails for status")
        var receivedError: InAppUpdateError?

        service.checkVersion { result in
            if case .failure(let error as InAppUpdateError) = result {
                receivedError = error
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2)
        XCTAssertEqual(receivedError, .unexpectedStatusCode(500))
    }

    func testCheckVersionFailsOnEmptyData() {
        let response = HTTPURLResponse(
            url: URL(string: "https://itunes.apple.com/lookup?id=\(testAppStoreID)")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )
        URLProtocolStub.setStub(.init(data: Data(), response: response, error: nil))

        let service = AppStoreService(
            appStoreID: testAppStoreID,
            session: URLProtocolStubSession.makeSession(),
            mapper: AppStoreResponseMapper(currentVersion: { "3.5.0" }),
            logger: SpyUpdateLogger()
        )

        let expectation = expectation(description: "checkVersion fails for empty data")
        var receivedError: InAppUpdateError?

        service.checkVersion { result in
            if case .failure(let error as InAppUpdateError) = result {
                receivedError = error
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2)
        XCTAssertEqual(receivedError, .emptyResponseData)
    }

    func testCheckVersionFailsOnInvalidPayload() {
        let response = HTTPURLResponse(
            url: URL(string: "https://itunes.apple.com/lookup?id=\(testAppStoreID)")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )
        URLProtocolStub.setStub(.init(data: Data("not-json".utf8), response: response, error: nil))

        let service = AppStoreService(
            appStoreID: testAppStoreID,
            session: URLProtocolStubSession.makeSession(),
            mapper: AppStoreResponseMapper(currentVersion: { "3.5.0" }),
            logger: SpyUpdateLogger()
        )

        let expectation = expectation(description: "checkVersion fails for invalid payload")
        var receivedError: InAppUpdateError?

        service.checkVersion { result in
            if case .failure(let error as InAppUpdateError) = result {
                receivedError = error
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 2)
        XCTAssertEqual(receivedError, .invalidResponseFormat)
    }
}
