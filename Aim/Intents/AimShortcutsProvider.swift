import AppIntents

struct AimShortcutsProvider: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: StartProfileIntent(),
      phrases: [
        "Lock in with \(.applicationName)",
        "Lock in with \(\.$profile) in \(.applicationName)",
        "Block my apps with \(.applicationName)",
      ],
      shortTitle: "Lock In",
      systemImageName: "play.circle"
    )
    AppShortcut(
      intent: StopActiveSessionIntent(),
      phrases: [
        "End my session in \(.applicationName)",
        "Unblock my apps with \(.applicationName)",
      ],
      shortTitle: "End Session",
      systemImageName: "stop.circle"
    )
    AppShortcut(
      intent: PauseActiveSessionIntent(),
      phrases: [
        "Hold my session in \(.applicationName)",
        "Pause my blocks with \(.applicationName)",
      ],
      shortTitle: "Pause",
      systemImageName: "pause.circle"
    )
    AppShortcut(
      intent: StartBreakIntent(),
      phrases: [
        "Begin a break in \(.applicationName)",
        "Break time in \(.applicationName)",
      ],
      shortTitle: "Start Break",
      systemImageName: "cup.and.saucer"
    )
    AppShortcut(
      intent: EndBreakIntent(),
      phrases: [
        "Finish my break in \(.applicationName)",
        "Back from break in \(.applicationName)",
      ],
      shortTitle: "End Break",
      systemImageName: "play.circle"
    )
    AppShortcut(
      intent: CheckSessionActiveIntent(),
      phrases: [
        "Are my apps blocked in \(.applicationName)",
        "Is \(.applicationName) running a session",
      ],
      shortTitle: "Is Aim On",
      systemImageName: "checkmark.circle"
    )
    AppShortcut(
      intent: GetActiveSessionInfoIntent(),
      phrases: [
        "Which profile is running in \(.applicationName)",
        "Show my session in \(.applicationName)",
      ],
      shortTitle: "Current Session",
      systemImageName: "info.circle"
    )
  }
}
