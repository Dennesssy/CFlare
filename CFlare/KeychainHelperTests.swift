//
//  KeychainHelperTests.swift
//  CFlareTests
//
//  Created: tests for KeychainHelper (uses service prefix override to avoid polluting real keychain).
//

import Testing
@testable import CFlare
import Foundation

struct KeychainHelperTests {

    @Test("save, read, and delete token roundtrip") func testTokenRoundtrip() async throws {
        // Use a test prefix to avoid polluting the developer keychain entry for the app
        KeychainHelper.setServicePrefixForTesting("com.cflare.tests")

        let token = "test-token-123"
        let saveStatus = KeychainHelper.save(token: token)
        #expect(saveStatus == errSecSuccess, "token save should return success status")

        let read = KeychainHelper.read()
        #expect(read == token, "read token should match saved token")

        let deleteStatus = KeychainHelper.delete()
        #expect(deleteStatus == errSecSuccess, "delete should succeed")

        let readAfterDelete = KeychainHelper.read()
        #expect(readAfterDelete == nil, "token should be gone after delete")

        // Clean up service override
        KeychainHelper.setServicePrefixForTesting(nil)
    }

    @Test("save, read, and delete account id roundtrip") func testAccountIdRoundtrip() async throws {
        KeychainHelper.setServicePrefixForTesting("com.cflare.tests")

        let accountId = "acct-test-456"
        let saveStatus = KeychainHelper.saveAccountId(accountId)
        #expect(saveStatus == errSecSuccess, "account id save should return success status")

        let read = KeychainHelper.readAccountId()
        #expect(read == accountId, "read account id should match saved value")

        let deleteStatus = KeychainHelper.delete()
        #expect(deleteStatus == errSecSuccess, "delete should succeed")

        let readAfterDelete = KeychainHelper.readAccountId()
        #expect(readAfterDelete == nil, "account id should be gone after delete")

        KeychainHelper.setServicePrefixForTesting(nil)
    }

}
