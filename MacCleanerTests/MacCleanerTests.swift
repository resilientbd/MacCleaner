//
//  MacCleanerTests.swift
//  MacCleanerTests
//
//  Created by Sk Faisal on 11/5/26.
//

import Testing
@testable import MacCleaner

struct MacCleanerTests {
    @Test func safetyPolicyBlocksSystemPaths() async throws {
        let policy = SafetyPolicy()
        #expect(policy.canDelete(path: "/System/Library/Test") == false)
        #expect(policy.canDelete(path: "/usr/local/bin/tool") == false)
        #expect(policy.canDelete(path: "/Users/demo/Library/Caches/sample.cache") == true)
    }
}
