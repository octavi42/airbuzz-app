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

// The guide starts on the steps, which work without the Shortcuts prompt field.
check(SetupGuide.defaultMethod == .steps, "the guide opens on the steps")
check(SetupGuide.Method.allCases.first == .steps, "steps is the first method")

for app in SetupGuide.apps {
    let steps = SetupGuide.steps(for: app)
    let text = steps.joined(separator: " ")
    check(steps.count >= 3 && steps.count <= 5, "\(app): 3 to 5 steps")
    check(text.contains("Automation"), "\(app): names the Automation tab")
    check(text.contains("Notification"), "\(app): names the Notification trigger")
    check(text.contains("Run Immediately"), "\(app): names Run Immediately")
    check(text.contains("Buzz My Air"), "\(app): names the Buzz My Air action")
    check(!text.contains("\u{2014}"), "\(app): no em dash in steps")
    check(!SetupGuide.prompt(for: app).contains("\u{2014}"), "\(app): no em dash in prompt")
}

check(SetupGuide.steps(for: "WhatsApp").joined().contains("WhatsApp"), "steps name the chosen app")
check(!SetupGuide.steps(for: SetupGuide.anyApp).joined().contains(SetupGuide.anyApp), "any app: steps do not say 'Any app'")
check(SetupGuide.prompt(for: "Slack").contains("notification from Slack"), "prompt names the chosen app")
check(SetupGuide.prompt(for: SetupGuide.anyApp).contains("notification from any app"), "prompt covers any app")
check(SetupGuide.apps.first == SetupGuide.anyApp, "Any app is the first choice")

// A dialog would show as a banner on every notification that runs the automation.
let result: Any = try await BuzzMyAirIntent().perform()
check(!(result is any ProvidesDialog), "Buzz My Air returns no dialog")

if failures > 0 {
    print("\(failures) logic check(s) failed")
    exit(1)
}
print("logic tests passed")
