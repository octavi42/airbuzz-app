<p align="center">
  <img src="docs/images/icon.png" width="112" alt="AirBuzz icon">
</p>

<h1 align="center">AirBuzz</h1>

<p align="center">
  Your Fitbit Air buzzes when your iPhone does.<br>
  <a href="https://apps.apple.com/app/id6837801723"><strong>Download on the App Store</strong></a> ·
  <a href="https://airbuzz.tavi.ceo">Website</a>
</p>

<p align="center">
  <img src="docs/images/app.jpg" width="240" alt="AirBuzz main screen">
  &nbsp;&nbsp;
  <img src="docs/images/setup.jpg" width="240" alt="Notification setup guide">
</p>

AirBuzz makes your Fitbit Air vibrate for the iPhone notifications you choose. Get a quiet tap for a call, a message from one person, or an alert from an app like WhatsApp or Slack. Your iPhone decides when to run the automation, so AirBuzz never reads your notifications.

The app is free to download. You need an iPhone running iOS 27 or later and a Fitbit Air already paired with it.

## Set up your first alert

1. Turn on Bluetooth, open AirBuzz and tap the band to test a buzz.
2. Tap **Buzz on notifications** and choose an app.
3. Follow the guide to create a **Notification** automation in Shortcuts. Choose **Run Immediately** and use the **Buzz My Air** action.
4. Send yourself a test notification. Repeat the setup for each app you want to hear from.

You can also use the prompt in AirBuzz to create the automation in Shortcuts. If *Describe a Shortcut* opens with an empty field, paste the copied prompt.

## How it works

There is no API to vibrate the band, so AirBuzz speaks its protocol directly:

```
Bluetooth LE  →  Gattlink  →  DTLS 1.2 (PSK)  →  CoAP /settings
```

The **Buzz My Air** App Intent changes the band's haptic intensity setting, which makes the motor pulse. Flip switches between Low and High and leaves the new setting in place. Double changes it and restores it. After each buzz AirBuzz hands the connection back to Google Health so it can keep syncing.

- **Timer** sets a countdown on a dial, up to 60 minutes, and buzzes the band at zero. With the app open it buzzes directly; if iOS has suspended the app, a notification fires instead, and a Shortcuts notification automation on AirBuzz can run Buzz My Air.
- **Vibration** controls how the setting is written. Quick sends both values in one message. Split sends two messages with no gap. Double spaces them 800 ms apart. The number of pulses varies by band. A shortcut with no vibration chosen uses the one picked in the app.
- Requests that arrive together run in order. Each one is capped at 25 seconds.

## Build from source

Needs macOS, Xcode with the iOS 27 SDK, CMake, Ninja and XcodeGen. Everything else is vendored.

```sh
bash scripts/check.sh
```

That builds the C core for macOS and iOS, runs the fake-band loopback tests under AddressSanitizer and UBSan, generates the Xcode project and compiles the app. Then open `App/AirBuzz.xcodeproj`, set your signing team and run it on your iPhone.

| Path | What's there |
| --- | --- |
| `App/` | SwiftUI app, CoreBluetooth transport, the App Intent |
| `Core/` | C11 session wrapper over the Golden Gate stack, plus a fake band for tests |
| `Vendor/golden-gate/` | Pinned Golden Gate core with mbedTLS 2.28 (Apache 2.0) |
| `scripts/` | `check.sh` (the full gate) and `build-core.sh` |

## Copyright

Copyright © 2026 Octavian Cristea. All rights reserved. See the [copyright notice](COPYRIGHT.md) for details and third-party licenses.

## Disclaimer

AirBuzz is an independent project. It is not affiliated with or endorsed by Google or Fitbit. Golden Gate is distributed under Apache 2.0. See its [license](Vendor/golden-gate/LICENSE) and [notice](Vendor/golden-gate/NOTICE).
