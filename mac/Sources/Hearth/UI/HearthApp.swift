import ServiceManagement
import SwiftUI

@main
struct HearthApp: App {
    @State private var store = ThermostatStore.shared
    @State private var auth = AuthService.shared
    @State private var meetingCool = MeetingCoolRunner(sink: ThermostatStore.shared, mic: CoreAudioMic())

    private var launchAtLogin: LaunchAtLogin {
        LaunchAtLogin(service: SMAppService.mainApp, defaults: .standard, isDemo: store.isDemo)
    }

    /// First run opens setup on its own. HEARTH_ONBOARDING=1 forces it, for screenshots.
    private var showSetupAtLaunch: Bool {
        if ProcessInfo.processInfo.environment["HEARTH_ONBOARDING"] == "1" { return true }
        return !store.isDemo && !auth.isSignedIn
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(store)
                .environment(auth)
        } label: {
            MenuBarLabel(thermostat: store.selected)
                .task {
                    store.startPolling()
                    launchAtLogin.enableOnce(signedIn: auth.isSignedIn)
                }
                .task { await meetingCool.run() }
                .onChange(of: auth.isSignedIn) { _, signedIn in
                    launchAtLogin.enableOnce(signedIn: signedIn)
                }
        }
        .menuBarExtraStyle(.window)

        Window("Hearth", id: SetupWindow.id) {
            SetupWindow()
                .environment(store)
                .environment(auth)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .defaultLaunchBehavior(showSetupAtLaunch ? .presented : .suppressed)

        // Only shown in demo mode, so the panel can be viewed and captured as a window.
        Window("Hearth Demo", id: "demo") {
            PopoverView()
                .environment(store)
                .environment(auth)
                .background(.regularMaterial)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(store.isDemo ? .presented : .suppressed)
    }
}

struct MenuBarLabel: View {
    let thermostat: Thermostat?

    var body: some View {
        switch MenuBarContent(thermostat: thermostat) {
        case .thermometer:
            Image(systemName: "thermometer.medium")
        case let .reading(temperature, status):
            HStack(spacing: 4) {
                Text(temperature)
                    .monospacedDigit()
                Image(nsImage: StatusWord.image(status))
                    .renderingMode(.original)
            }
        }
    }
}
