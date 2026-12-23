import SwiftUI

/// The reminder's switch on the trophy wall (see .scratch/streak/spec.md).
struct ReminderToggle: View {
    private let reminder = Reminder()
    @State private var permission = Reminder.Permission.notAsked
    @State private var on = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Promemoria alle 19:00", isOn: Binding { on } set: { touch($0) })
                .font(.body.weight(.semibold))
                // The wall is dark in light mode too: the light switch, when off, fades into it.
                .environment(\.colorScheme, .dark)
            Text(permission == .denied ? "Le notifiche sono bloccate nelle impostazioni di iOS." : "Solo se non hai ancora concluso la sfida.")
                .font(.callout)
                .foregroundStyle(Color(hex: "#bfe0da"))
        }
        // Also on the way back from the iOS settings.
        .task(id: scenePhase) { await read() }
    }

    private func touch(_ wanted: Bool) {
        on = wanted
        Task {
            if await reminder.turn(wanted, permission), let settings = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(settings) }
            await read()
        }
    }

    private func read() async {
        permission = await Reminder.permission()
        on = reminder.isOn(permission)
    }
}
