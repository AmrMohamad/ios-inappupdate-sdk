//
//  ItunesLookupRequestTests.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import XCTest
@testable import InAppUpdate

final class ItunesLookupRequestTests: XCTestCase {
    private let testAppStoreID = "1234567890"

    func testMakeURLRequestBuildsLookupURL() throws {
        let request = try ItunesLookupRequest(appStoreID: testAppStoreID).makeURLRequest()
        let components = try XCTUnwrap(URLComponents(url: try XCTUnwrap(request.url), resolvingAgainstBaseURL: false))

        XCTAssertEqual(components.scheme, "https")
        XCTAssertEqual(components.host, "itunes.apple.com")
        XCTAssertEqual(components.path, "/lookup")
        XCTAssertEqual(components.queryItems?.first { $0.name == "id" }?.value, testAppStoreID)
    }

    func testMakeURLRequestPreservesPercentSafeID() throws {
        let request = try ItunesLookupRequest(appStoreID: "123 456").makeURLRequest()
        let components = try XCTUnwrap(URLComponents(url: try XCTUnwrap(request.url), resolvingAgainstBaseURL: false))

        XCTAssertEqual(components.queryItems?.first { $0.name == "id" }?.value, "123 456")
        XCTAssertTrue(request.url?.absoluteString.contains("id=123%20456") == true)
    }
}
