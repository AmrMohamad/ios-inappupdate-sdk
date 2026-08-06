//
//  AppStoreResponseMapperTests.swift
//  InAppUpdateTests
//
//  Created by Amr Mohamad on 06/08/2026.
//

import XCTest
@testable import InAppUpdate

final class AppStoreResponseMapperTests: XCTestCase {

    func testParseSuccessReturnsVersionInfo() throws {
        let data = try fixtureData(named: "lookup-success")
        let mapper = AppStoreResponseMapper(currentVersion: { "3.5.0" })

        let info = try mapper.parse(data)

        XCTAssertEqual(info.current, "3.5.0")
        XCTAssertEqual(info.store, "3.10.0")
        XCTAssertEqual(info.appId, "1234567890")
    }

    func testParseEmptyResultsThrowsInvalidResponseFormat() throws {
        let data = try fixtureData(named: "lookup-empty")
        let mapper = AppStoreResponseMapper(currentVersion: { "3.5.0" })

        XCTAssertThrowsError(try mapper.parse(data)) { error in
            XCTAssertEqual(error as? InAppUpdateError, .invalidResponseFormat)
        }
    }

    func testParseMalformedJSONThrowsInvalidResponseFormat() {
        let data = Data("not-json".utf8)
        let mapper = AppStoreResponseMapper(currentVersion: { "3.5.0" })

        XCTAssertThrowsError(try mapper.parse(data)) { error in
            XCTAssertEqual(error as? InAppUpdateError, .invalidResponseFormat)
        }
    }

    func testParseMissingVersionThrows() throws {
        let data = try fixtureData(named: "lookup-missing-version")
        let mapper = AppStoreResponseMapper(currentVersion: { "3.5.0" })

        XCTAssertThrowsError(try mapper.parse(data)) { error in
            XCTAssertEqual(error as? InAppUpdateError, .missingStoreVersion)
        }
    }

    func testParseMissingTrackIDThrows() throws {
        let data = try fixtureData(named: "lookup-missing-track-id")
        let mapper = AppStoreResponseMapper(currentVersion: { "3.5.0" })

        XCTAssertThrowsError(try mapper.parse(data)) { error in
            XCTAssertEqual(error as? InAppUpdateError, .missingTrackID)
        }
    }

    func testParseMissingInstalledVersionThrows() throws {
        let data = try fixtureData(named: "lookup-success")
        let mapper = AppStoreResponseMapper(currentVersion: { nil })

        XCTAssertThrowsError(try mapper.parse(data)) { error in
            XCTAssertEqual(error as? InAppUpdateError, .missingInstalledVersion)
        }
    }

    private func fixtureData(named name: String) throws -> Data {
        let url = try XCTUnwrap(
            Bundle.module.url(forResource: name, withExtension: "json")
        )
        return try Data(contentsOf: url)
    }
}
