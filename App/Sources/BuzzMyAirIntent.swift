import AppIntents
import CoreGraphics

/// How the strength setting is written to make the band pulse. Bands differ
/// in how many pulses each one gives, so the choice is left to the user.
enum BuzzMode: String, AppEnum, CaseIterable {
    case quick
    case single
    case split
    case double

    static let storageKey = "buzzMode"
    static var saved: BuzzMode {
        UserDefaults.standard.string(forKey: storageKey).flatMap(BuzzMode.init) ?? .single
    }

    var title: String {
        switch self {
        case .quick: "Quick"
        case .single: "Flip"
        case .split: "Split"
        case .double: "Double"
        }
    }

    var detail: String {
        switch self {
        case .quick: "Both values in one message"
        case .single: "One change that stays"
        case .split: "Two messages, no gap"
        case .double: "Two messages, 0.8 s apart"
        }
    }

    /// The write pattern as bars: horizontal offset, and whether it is a real change.
    var bars: [(offset: CGFloat, filled: Bool)] {
        switch self {
        case .quick: [(0, true), (5, true)]
        case .single: [(0, true)]
        case .split: [(0, true), (8, true)]
        case .double: [(0, true), (16, true)]
        }
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Vibration"
    static let caseDisplayRepresentations: [BuzzMode: DisplayRepresentation] = [
        .quick: DisplayRepresentation(title: "Quick", subtitle: "Both values in one message"),
        .single: DisplayRepresentation(title: "Flip", subtitle: "One change that stays"),
        .split: DisplayRepresentation(title: "Split", subtitle: "Two messages, no gap"),
        .double: DisplayRepresentation(title: "Double", subtitle: "Two messages, 0.8 s apart")
    ]
}

struct BuzzMyAirIntent: AppIntent {
    static let title: LocalizedStringResource = "Buzz My Air"
    static let description = IntentDescription("Pulse your Fitbit Air, then return its tracker channel to Google Health.")
    static let openAppWhenRun = false

    @Parameter(title: "Vibration") var mode: BuzzMode?

    /// No dialog: Shortcuts would show it as a banner on every notification that runs the automation.
    /// A band that is away (charging, left at home) is not an error here: a thrown error
    /// shows a failure banner on every notification. Other failures still throw.
    func perform() async throws -> some IntentResult {
        do {
            _ = try await AirLink.shared.buzz(mode ?? .saved)
        } catch let failure as AirFailure where failure.kind == .unreachable {
            return .result()
        }
        return .result()
    }
}

struct AirBuzzShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: BuzzMyAirIntent(),
            phrases: ["Buzz my Air with \(.applicationName)", "Make my Air buzz with \(.applicationName)"],
            shortTitle: "Buzz My Air",
            systemImageName: "waveform"
        )
    }
}
