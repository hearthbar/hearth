import Foundation
import Testing
@testable import Hearth

final class FakeLoginItem: LoginItemService {
    var registerCalls = 0
    var failure: Error?

    func register() throws {
        registerCalls += 1
        if let failure { throw failure }
    }
}

struct RegisterFailed: Error {}

@Suite("Launch at login")
struct LaunchAtLoginTests {
    let service = FakeLoginItem()
    let defaults = UserDefaults(suiteName: "LaunchAtLoginTests-\(UUID().uuidString)")!

    func policy(isDemo: Bool = false) -> LaunchAtLogin {
        LaunchAtLogin(service: service, defaults: defaults, isDemo: isDemo)
    }

    @Test func firstCallWhileSignedInRegistersAndSetsFlag() {
        policy().enableOnce(signedIn: true)
        #expect(service.registerCalls == 1)
        #expect(policy().hasEnabled)
    }

    @Test func secondCallDoesNotRegisterAgain() {
        policy().enableOnce(signedIn: true)
        policy().enableOnce(signedIn: true)
        #expect(service.registerCalls == 1)
    }

    @Test func userTurnedItOffStaysOff() {
        // Flag already set from an earlier run; the user since turned the switch off.
        policy().enableOnce(signedIn: true)
        service.registerCalls = 0
        policy().enableOnce(signedIn: true)
        #expect(service.registerCalls == 0)
    }

    @Test func demoModeNeverRegisters() {
        policy(isDemo: true).enableOnce(signedIn: true)
        #expect(service.registerCalls == 0)
        #expect(!policy().hasEnabled)
    }

    @Test func registerFailureStillCountsAsDone() {
        service.failure = RegisterFailed()
        policy().enableOnce(signedIn: true)
        #expect(service.registerCalls == 1)
        #expect(policy().hasEnabled)
        policy().enableOnce(signedIn: true)
        #expect(service.registerCalls == 1)
    }

    @Test func signedOutAtLaunchThenSignInRegisters() {
        // Launch while signed out does nothing; the sign-in that follows registers.
        policy().enableOnce(signedIn: false)
        #expect(service.registerCalls == 0)
        #expect(!policy().hasEnabled)
        policy().enableOnce(signedIn: true)
        #expect(service.registerCalls == 1)
    }
}
