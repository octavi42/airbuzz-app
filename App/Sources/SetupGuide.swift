import Foundation

/// The words of the automation setup guide, kept apart from the view so they can be tested on a Mac.
/// Every step matches the iOS 27 Shortcuts app: Library > Automation > +, Edit, the Automation tab, a trigger.
enum SetupGuide {
    /// Two ways to make the automation. The prompt comes first: Shortcuts builds it from one sentence.
    enum Method: String, CaseIterable, Identifiable {
        case prompt
        case steps

        var id: String { rawValue }

        var title: String {
            switch self {
            case .steps: "Step by step"
            case .prompt: "With a prompt"
            }
        }
    }

    /// What the guide opens on.
    static let defaultMethod = Method.prompt

    /// What the user picks for an automation.
    enum Pick: Equatable {
        /// Several from a list, such as apps or sounds.
        case several([String])
        /// One optional name typed in, such as a contact.
        case person(label: String, placeholder: String)
        case none
    }

    /// The events that can make the band buzz, each a Shortcuts automation trigger.
    enum Kind: String, CaseIterable, Identifiable {
        case notifications, calls, messages, email, sounds, alarm, battery

        var id: String { rawValue }

        var title: String {
            switch self {
            case .notifications: "Notifications"
            case .calls: "Calls"
            case .messages: "Messages"
            case .email: "Email"
            case .sounds: "Sounds"
            case .alarm: "Alarm"
            case .battery: "Charged"
            }
        }

        var symbol: String {
            switch self {
            case .notifications: "bell.badge.fill"
            case .calls: "phone.fill"
            case .messages: "message.fill"
            case .email: "envelope.fill"
            case .sounds: "ear.fill"
            case .alarm: "alarm.fill"
            case .battery: "battery.100percent.bolt"
            }
        }

        var summary: String {
            switch self {
            case .notifications: "Buzz when the apps you pick send a notification."
            case .calls: "Buzz when the Phone app alerts you to a call, from anyone or one caller."
            case .messages: "Buzz when someone you pick sends you a message."
            case .email: "Buzz when an email arrives from a sender you pick."
            case .sounds: "Buzz when your iPhone hears a doorbell, a knock, an alarm and more."
            case .alarm: "Buzz on your wrist when an alarm goes off."
            case .battery: "Buzz when your iPhone is fully charged."
            }
        }

        /// The trigger's name in the Shortcuts Automation list.
        var trigger: String {
            switch self {
            case .notifications, .calls: "Notification"
            case .messages: "Message"
            case .email: "Email"
            case .sounds: "Sound Recognition"
            case .alarm: "Alarm"
            case .battery: "Battery Level"
            }
        }

        var pick: Pick {
            switch self {
            case .notifications: .several(SetupGuide.apps)
            case .sounds: .several(SetupGuide.sounds)
            case .calls: .person(label: "Caller", placeholder: "Anyone")
            case .messages: .person(label: "From", placeholder: "Anyone")
            case .email: .person(label: "Sender", placeholder: "Any address")
            case .alarm, .battery: .none
            }
        }

        /// What is selected before the user changes anything.
        var defaultPicks: [String] {
            switch self {
            case .notifications: ["Messages", "WhatsApp"]
            case .sounds: ["Doorbell"]
            default: []
            }
        }
    }

    static let apps = ["Messages", "WhatsApp", "Telegram", "Signal", "Slack", "Mail", "Gmail",
                       "Instagram", "Discord", "Teams", "Calendar"]
    static let sounds = ["Doorbell", "Door Knock", "Fire", "Smoke", "Siren", "Baby Crying",
                         "Dog", "Cat", "Kettle", "Water Running", "Glass Breaking"]

    /// What to tap in Shortcuts, in order. Picks are the chosen apps or sounds, or one typed name.
    static func steps(for kind: Kind, picks: [String]) -> [String] {
        let picks = clean(picks)
        var steps: [String] = []
        if kind == .sounds {
            // The button under the steps opens Sound Recognition for this kind, so Shortcuts is opened by hand.
            steps.append("Tap Open Sound Recognition below. Turn it on and choose the sounds you want.")
            steps.append("Open Shortcuts, tap Automation in the Library list, then tap +.")
        } else {
            steps.append("Tap Open Automations below, then tap + at the bottom.")
        }
        steps.append("Tap Edit at the top right, tap the Automation tab and choose \(kind.trigger).")
        steps.append(configure(kind, picks: picks))
        steps.append("Search Buzz My Air, add it and pick a vibration. Turn off Show When Run.")
        steps.append("Tap back to save. It runs on its own from now on, no tap needed.")
        return steps
    }

    private static func configure(_ kind: Kind, picks: [String]) -> String {
        switch kind {
        case .notifications:
            guard let first = picks.first else { return "Tap App and choose an app. Tap + to add more apps." }
            let rest = picks.dropFirst()
            return rest.isEmpty ? "Tap App and choose \(first)." : "Tap App and choose \(first). Tap + to add \(and(Array(rest)))."
        case .calls:
            guard let name = picks.first else { return "Tap App and choose Phone." }
            return "Tap App and choose Phone. Tap Add Filter and set Title contains \(name)."
        case .messages:
            guard let name = picks.first else { return "Tap Sender and choose a contact. Make one automation per person." }
            return "Tap Sender and choose \(name)."
        case .email:
            guard let name = picks.first else { return "Tap Email Address and type the sender's address." }
            return "Tap Email Address and type \(name)."
        case .sounds:
            return picks.isEmpty ? "Tap Sound and choose the sounds you want." : "Tap Sound and choose \(and(picks))."
        case .alarm:
            return "Keep Any Alarm and Goes Off, or tap them to pick one alarm."
        case .battery:
            return "Tap the level and set it to Rises Above 99%."
        }
    }

    /// Text to paste into Describe a shortcut, which builds the automation from a sentence.
    /// The bundled tutorial video, the same for every kind.
    static let video = "guide"

    /// Opens Describe a shortcut in Shortcuts with the prompt as text, so it can be filled in where iOS supports it.
    static func promptURL(_ prompt: String) -> URL? {
        var parts = URLComponents(string: "shortcuts://create-shortcut")
        parts?.queryItems = [URLQueryItem(name: "text", value: prompt)]
        return parts?.url
    }

    static func prompt(for kind: Kind, picks: [String]) -> String {
        let picks = clean(picks)
        let when: String = switch kind {
        case .notifications: "When I get a notification from \(picks.isEmpty ? "any app" : or(picks))"
        case .calls: picks.first.map { "When I get a notification from the Phone app with \($0) in the title" }
            ?? "When I get a notification from the Phone app"
        case .messages: "When I get a message from \(picks.first ?? "anyone")"
        case .email: "When I get an email from \(picks.first ?? "anyone")"
        case .sounds: "When my iPhone recognizes \(picks.isEmpty ? "a doorbell" : or(picks.map { $0.lowercased() }))"
        case .alarm: "When any alarm goes off"
        case .battery: "When my battery level rises above 99%"
        }
        return "\(when), run Buzz My Air from the AirBuzz app. Run it immediately without asking, and turn off Show When Run."
    }

    private static func clean(_ picks: [String]) -> [String] {
        picks.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    static func and(_ items: [String]) -> String { join(items, "and") }
    static func or(_ items: [String]) -> String { join(items, "or") }

    private static func join(_ items: [String], _ word: String) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " \(word) " + items.last!
    }
}
