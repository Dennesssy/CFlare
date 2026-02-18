//
//  KeychainHelperTests.swift
//  CFlareTests
//
//  Converted from macro-based tests to XCTest
//

@testable import CFlare
import Foundation
import XCTest

final class KeychainHelperTests: XCTestCase {

    override func tearDown() {
        // Ensure override is cleared between tests
        KeychainHelper.setServicePrefixForTesting(nil)
        super.tearDown()
    }

    func testTokenRoundtrip() throws {
        // Use a test prefix to avoid polluting the developer keychain entry for the app
        KeychainHelper.setServicePrefixForTesting("com.cflare.tests")

        let token = "test-token-123"
        let saveStatus = KeychainHelper.save(token: token)
        XCTAssertEqual(saveStatus, errSecSuccess, "token save should return success status")

        let read = KeychainHelper.read()
        XCTAssertEqual(read, token, "read token should match saved token")

        let deleteStatus = KeychainHelper.delete()
        XCTAssertEqual(deleteStatus, errSecSuccess, "delete should succeed")

        let readAfterDelete = KeychainHelper.read()
        XCTAssertNil(readAfterDelete, "token should be gone after delete")
    }

    func testAccountIdRoundtrip() throws {
        KeychainHelper.setServicePrefixForTesting("com.cflare.tests")

        let accountId = "acct-test-456"
        let saveStatus = KeychainHelper.saveAccountId(accountId)
        XCTAssertEqual(saveStatus, errSecSuccess, "account id save should return success status")

        let read = KeychainHelper.readAccountId()
        XCTAssertEqual(read, accountId, "read account id should match saved value")

        let deleteStatus = KeychainHelper.delete()
        XCTAssertEqual(deleteStatus, errSecSuccess, "delete should succeed")

        let readAfterDelete = KeychainHelper.readAccountId()
        XCTAssertNil(readAfterDelete, "account id should be gone after delete")
    }
}
