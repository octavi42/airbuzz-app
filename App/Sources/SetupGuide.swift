/// The words of the notification setup guide, kept apart from the view so they can be tested on a Mac.
enum SetupGuide {
    /// Two ways to make the automation. Steps come first: they need nothing but the Shortcuts app.
    enum Method: String, CaseIterable, Identifiable {
        case steps
        case prompt

        var id: String { rawValue }

        var title: String {
            switch self {
            case .steps: "Step by step"
            case .prompt: "With a prompt"
            }
        }
    }

    /// What the guide opens on.
    static let defaultMethod = Method.steps

    static let anyApp = "Any app"
    static let apps = [anyApp, "Messages", "WhatsApp", "Telegram", "Signal", "Slack", "Mail", "Instagram", "Discord"]

    /// What to tap in Shortcuts, in order.
    static func steps(for app: String) -> [String] {
        [
            "Open Shortcuts and tap Automation.",
            "Tap +, then choose Notification.",
            app == anyApp
                ? "Select every app you want and pick Run Immediately."
                : "Choose \(app) and pick Run Immediately.",
            "Add an action: search AirBuzz and pick Buzz My Air (not Run Shortcut)."
        ]
    }

    /// Text to paste into the Shortcuts field that builds an automation from a description.
    static func prompt(for app: String) -> String {
        let trigger = app == anyApp ? "any app" : app
        return "When I get a notification from \(trigger), Buzz my Air with AirBuzz. Run immediately, without asking or notifying. Buzz my Air with AirBuzz is an action from the AirBuzz app, not a shortcut."
    }
}
