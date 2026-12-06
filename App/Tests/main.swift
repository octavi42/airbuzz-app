import AppIntents
import Foundation

/// Logic tests that run on a Mac: no simulator, no band. Built and run by scripts/check.sh.
nonisolated(unsafe) var failures = 0

func check(_ ok: Bool, _ what: String) {
    if !ok {
        failures += 1
        print("FAIL: \(what)")
    }
}

// The guide starts on the prompt, which Shortcuts turns into the automation.
check(SetupGuide.defaultMethod == .prompt, "the guide opens on the prompt")
check(SetupGuide.Method.allCases.first == .prompt, "the prompt is the first method")
let promptURL = SetupGuide.promptURL("When I get a message, run Buzz My Air & more")
check(promptURL?.scheme == "shortcuts" && promptURL?.host == "create-shortcut", "the prompt opens Describe a shortcut")
check(URLComponents(url: promptURL!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value == "When I get a message, run Buzz My Air & more", "the prompt survives the URL")

for kind in SetupGuide.Kind.allCases {
    for picks in [kind.defaultPicks, [], ["Mom"], ["Slack", "Signal", "Mail"]] {
        let steps = SetupGuide.steps(for: kind, picks: picks)
        let text = steps.joined(separator: " ")
        let prompt = SetupGuide.prompt(for: kind, picks: picks)
        let name = "\(kind.rawValue) \(picks)"
        check(steps.count >= 4 && steps.count <= 6, "\(name): 4 to 6 steps")
        check(text.contains("Automation"), "\(name): names Automation")
        check(text.contains("Tap Edit"), "\(name): says to tap Edit (iOS 27 opens Describe a shortcut first)")
        check(text.contains(kind.trigger), "\(name): names the \(kind.trigger) trigger")
        check(text.contains("Buzz My Air"), "\(name): names the Buzz My Air action")
        check(text.contains("Show When Run"), "\(name): says to turn off Show When Run")
        check(!text.contains("Run Immediately"), "\(name): no Run Immediately (gone in iOS 27)")
        check(prompt.contains("Buzz My Air") && prompt.contains("AirBuzz"), "\(name): prompt names the action")
        check(!(text + prompt).contains("\u{2014}"), "\(name): no em dash")
        if case .several(let options) = kind.pick, picks == kind.defaultPicks {
            check(picks.allSatisfy(options.contains), "\(name): default picks are offered choices")
            check(picks.allSatisfy(text.contains), "\(name): steps name every pick")
        }
    }
    check(!kind.title.isEmpty && !kind.summary.isEmpty && !kind.symbol.isEmpty, "\(kind.rawValue): has title, summary, symbol")
}

check(SetupGuide.Kind.allCases.first == .notifications, "notifications come first")
check(SetupGuide.steps(for: .notifications, picks: ["WhatsApp", "Slack", "Mail"]).joined(separator: " ")
      .contains("choose WhatsApp. Tap + to add Slack and Mail."), "notifications: first app, then + for the rest")
check(SetupGuide.prompt(for: .notifications, picks: ["Slack", "Mail"]).contains("notification from Slack or Mail"), "prompt joins apps with or")
check(SetupGuide.prompt(for: .notifications, picks: []).contains("notification from any app"), "prompt covers any app")
check(SetupGuide.steps(for: .calls, picks: ["Mom"]).joined().contains("Title contains Mom"), "calls: filter on the caller name")
check(!SetupGuide.steps(for: .calls, picks: ["  "]).joined().contains("Add Filter"), "calls: blank caller means anyone")
check(SetupGuide.steps(for: .messages, picks: ["Mom"]).joined().contains("Sender and choose Mom"), "messages: picks the sender")
check(SetupGuide.steps(for: .sounds, picks: ["Doorbell"]).first?.contains("Sound Recognition") == true, "sounds: Settings step first")
check(!SetupGuide.steps(for: .sounds, picks: ["Doorbell"]).contains { $0.contains("Open Automations") }, "sounds: no step names a button that is not there")
check(SetupGuide.steps(for: .calls, picks: []).first?.contains("Open Automations below") == true, "calls: first step names the button")
check(SetupGuide.and(["A", "B", "C"]) == "A, B and C", "and-list")
check(!BuzzMode.allCases.map(\.rawValue).contains("same"), "Same mode is gone (it never buzzed)")

// A dialog would show as a banner on every notification that runs the automation.
let result: Any = try await BuzzMyAirIntent().perform()
check(!(result is any ProvidesDialog), "Buzz My Air returns no dialog")

if failures > 0 {
    print("\(failures) logic check(s) failed")
    exit(1)
}
print("logic tests passed")
