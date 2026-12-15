import Foundation
import ServiceManagement

/// Registers the app as a login item.
protocol LoginItemService {
    func register() throws
}

extension SMAppService: LoginItemService {}

/// Turns open-at-login on once, the first time Hearth is signed in on this Mac.
/// After that the switch in the account window is the user's alone.
struct LaunchAtLogin {
    static let flagKey = "launchAtLoginEnabledOnce"

    let service: LoginItemService
    let defaults: UserDefaults
    let isDemo: Bool

    var hasEnabled: Bool { defaults.bool(forKey: Self.flagKey) }

    /// Call at launch and after sign-in. Failures are silent and still count as done.
    func enableOnce(signedIn: Bool) {
        guard signedIn, !isDemo, !hasEnabled else { return }
        defaults.set(true, forKey: Self.flagKey)
        try? service.register()
    }
}
