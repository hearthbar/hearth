import SwiftUI

struct PopoverView: View {
    @Environment(ThermostatStore.self) private var store
    @Environment(AuthService.self) private var auth
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            if !store.isDemo && (auth.config == nil || !auth.isSignedIn) {
                WelcomeCard()
            } else if let t = store.selected {
                ThermostatView(t: t)
            } else {
                loading
            }
        }
        .frame(width: 320)
        .task { await store.refresh() }
        .onChange(of: auth.isSignedIn) { _, signedIn in
            if signedIn { Task { await store.refresh() } } else { store.reset() }
        }
    }

    private var loading: some View {
        VStack(spacing: 12) {
            if let error = store.error {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.largeTitle).foregroundStyle(.orange)
                Text(error).multilineTextAlignment(.center).font(.callout)
                HStack {
                    Button("Retry") { Task { await store.refresh() } }
                    Button("Settings") { openWindow.setup() }
                }
            } else {
                ProgressView()
                Text("Finding your thermostat").foregroundStyle(.secondary)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, minHeight: 220)
    }
}

struct ThermostatView: View {
    @Environment(ThermostatStore.self) private var store
    let t: Thermostat
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 12) {
            FaceCard(t: t)
                .zIndex(1)
            if let error = store.error {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            footer
        }
        .padding(14)
        .disabled(!t.isOnline)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            status
            Spacer()
            Button {
                Task { await store.refresh() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .rotationEffect(.degrees(store.isLoading ? 360 : 0))
                    .animation(store.isLoading ? .linear(duration: 1).repeatForever(autoreverses: false) : .default,
                               value: store.isLoading)
            }
            .buttonStyle(IconButtonStyle())
            .help("Refresh")
            Menu {
                Button("Account and Settings") { openWindow.setup() }
                Divider()
                Button("Quit Hearth") { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .disabled(false)
    }

    /// Online dot plus when the data was last fetched.
    private var status: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(t.isOnline ? (store.isStale ? Color.orange : Color.green) : Color.red)
                .frame(width: 6, height: 6)
            TimelineView(.periodic(from: .now, by: 15)) { _ in
                Text(statusLine)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private var statusLine: String {
        guard t.isOnline else { return "Offline" }
        guard let updated = store.lastUpdated else { return "Connecting" }
        let when = updated.formatted(.relative(presentation: .named))
        return store.isStale ? "Last updated \(when)" : "Updated \(when)"
    }
}

// MARK: - Button styles

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(width: 24, height: 24)
            .background(.primary.opacity(configuration.isPressed ? 0.12 : 0), in: Circle())
            .contentShape(Circle())
    }
}
