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

// An automation that throws shows a failure banner on every notification.
// A band that is away must stay quiet; a real fault must still be reported.
func buzzThrows(_ failure: AirFailure) async -> Bool {
    AirLink.failure = failure
    defer { AirLink.failure = nil }
    do { _ = try await BuzzMyAirIntent().perform() } catch { return true }
    return false
}
check(await buzzThrows(.notFound) == false, "Buzz My Air stays quiet when no band is found")
check(await buzzThrows(AirFailure(message: "The band disconnected.", kind: .unreachable)) == false, "quiet when the band drops before the session")
check(await buzzThrows(AirFailure(message: "Turn on Bluetooth to reach your Fitbit Air.")), "Bluetooth off is still an error")
check(await buzzThrows(AirFailure(message: "Band did not answer")), "a band that is connected but silent is still an error")
check(await buzzThrows(.linkTimeout(connected: false)) == false, "quiet when the band never connects")
check(await buzzThrows(.linkTimeout(connected: true)), "a band that connects and then stalls is still an error")
check(AirFailure(message: "x").kind == .other, "failures are loud unless marked unreachable")

// The shared Activity log names the build and the phone, then the lines in order.
let report = ActivityReport.text(lines: ["10:00:01  +0 ms  Starting band handshake", "10:00:13  +12010 ms  Handshake failed: 0 packets from band, link not opened, no TLS error"],
                                 result: "Band did not answer", version: "1.1", build: "11", system: "iOS 27.2", device: "iPhone18,1")
let reportLines = report.components(separatedBy: "\n")
check(reportLines.first == "AirBuzz 1.1 (11)", "report: starts with the version and build")
check(reportLines.dropFirst().first == "iPhone18,1, iOS 27.2", "report: names the phone and iOS")
check(reportLines.contains("Last result: Band did not answer"), "report: carries the last result")
check(reportLines.suffix(2).first?.hasSuffix("Starting band handshake") == true && reportLines.last?.contains("0 packets from band") == true, "report: lines oldest first")
check(ActivityReport.text(lines: [], result: nil, version: "1.1", build: "11", system: "iOS 27.2", device: "iPhone18,1").hasSuffix("No activity yet"), "report: says when the log is empty")
check(!report.contains("\u{2014}"), "report: no em dash")

if failures > 0 {
    print("\(failures) logic check(s) failed")
    exit(1)
}
print("logic tests passed")
