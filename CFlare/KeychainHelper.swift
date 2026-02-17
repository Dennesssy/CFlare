//
//  KeychainHelper.swift
//  CFlare
//
//  Updated: aggregated delete status and test-friendly service override.
//

import Foundation
import Security

final class KeychainHelper {

    // Test-time prefix override so unit tests don't pollute the developer/system keychain.
    // Call KeychainHelper.setServicePrefixForTesting("com.example.CFlare.test") in tests.
    private static var servicePrefixOverride: String?

    static func setServicePrefixForTesting(_ prefix: String?) {
        servicePrefixOverride = prefix
    }

    private static var service: String {
        let bundleID = servicePrefixOverride ?? (Bundle.main.bundleIdentifier ?? "com.example.CFlare")
        return "\(bundleID).api-token"
    }

    private static var accountIdService: String {
        let bundleID = servicePrefixOverride ?? (Bundle.main.bundleIdentifier ?? "com.example.CFlare")
        return "\(bundleID).account-id"
    }

    private static let account = "cloudflare"
    private static let accountIdAccount = "cloudflare-account"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    private static var accountIdBaseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: accountIdService,
            kSecAttrAccount as String: accountIdAccount
        ]
    }

    // MARK: - Save Token
    @discardableResult
    static func save(token: String) -> OSStatus {
        guard let data = token.data(using: .utf8) else {
            return errSecInvalidData
        }

        let updateQuery = baseQuery
        var attributesToUpdate: [String: Any] = [
            kSecValueData as String: data
        ]
        #if os(iOS)
        attributesToUpdate[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        #endif

        let updateStatus = SecItemUpdate(updateQuery as CFDictionary, attributesToUpdate as CFDictionary)
        if updateStatus == errSecSuccess {
            return updateStatus
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = data
            #if os(iOS)
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            #endif
            return SecItemAdd(addQuery as CFDictionary, nil)
        }

        return updateStatus
    }

    // MARK: - Save Account ID
    @discardableResult
    static func saveAccountId(_ accountId: String) -> OSStatus {
        guard let data = accountId.data(using: .utf8) else {
            return errSecInvalidData
        }

        let updateQuery = accountIdBaseQuery
        var attributesToUpdate: [String: Any] = [
            kSecValueData as String: data
        ]
        #if os(iOS)
        attributesToUpdate[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        #endif

        let updateStatus = SecItemUpdate(updateQuery as CFDictionary, attributesToUpdate as CFDictionary)
        if updateStatus == errSecSuccess {
            return updateStatus
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = accountIdBaseQuery
            addQuery[kSecValueData as String] = data
            #if os(iOS)
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            #endif
            return SecItemAdd(addQuery as CFDictionary, nil)
        }

        return updateStatus
    }

    // MARK: - Read Token
    static func read() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = kCFBooleanTrue!
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)

        guard status == errSecSuccess,
              let retrievedData = dataTypeRef as? Data,
              let token = String(data: retrievedData, encoding: .utf8) else {
            return nil
        }

        return token
    }

    // MARK: - Read Account ID
    static func readAccountId() -> String? {
        var query = accountIdBaseQuery
        query[kSecReturnData as String] = kCFBooleanTrue!
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)

        guard status == errSecSuccess,
              let retrievedData = dataTypeRef as? Data,
              let accountId = String(data: retrievedData, encoding: .utf8) else {
            return nil
        }

        return accountId
    }

    // MARK: - Delete Token(s)
    /// Attempts to delete token and account id entries. Returns `errSecSuccess` only if both deletes succeed.
    /// If one fails, returns that OSStatus so callers can inspect the error.
    @discardableResult
    static func delete() -> OSStatus {
        let tokenStatus = SecItemDelete(baseQuery as CFDictionary)
        let accountIdStatus = SecItemDelete(accountIdBaseQuery as CFDictionary)

        // If both succeeded, return success.
        if tokenStatus == errSecSuccess && accountIdStatus == errSecSuccess {
            return errSecSuccess
        }

        // Prefer returning the non-success code if any; otherwise return accountIdStatus.
        if tokenStatus != errSecSuccess {
            return tokenStatus
        }
        return accountIdStatus
    }
}
