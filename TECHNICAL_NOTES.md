# Technical notes

## Files
- `project.yml` — XcodeGen spec. `info.path: App/Info.plist` is mandatory: without it XcodeGen fails with
  `Decoding failed at "path": Nothing found`. XcodeGen rewrites that plist from `info.properties`.
- `.github/workflows/build.yml` — macOS runner, unsigned IPA, artifact `PocketInterpreter-ipa`. Must sit at repo root.
- `App/AudioRouteManager.swift` — session, routing, tests, earbud privacy guard, diagnostics.
- `App/ContentView.swift`, `App/ToneFactory.swift`, `App/PocketInterpreterApp.swift`.

## Required behavior
Spanish speech -> Vietnamese audio in earbuds only. Vietnamese speech -> Spanish audio on iPhone speaker.
iPhone mic captures both. No private APIs, no jailbreak, no hardcoded API keys.

## Routing decisions
- Earbuds: `.playAndRecord`, `[.allowBluetoothA2DP]`. Speaker: `.playAndRecord`, `[.defaultToSpeaker]` + override.
- HFP avoided (lower quality, earbud mic).
- `dualRoute` needs iOS 26.2+; XS Max stops at iOS 18.
- `.multiRoute` clears `.allowBluetoothA2DP` (Apple docs, as recorded in REVIEW_NOTES.md), so the
  simultaneous test is diagnostic only.
- Liberty 5 lists SBC, AAC, LDAC; iOS does not use LDAC.

## Known code limitations (not changed)
- Single tone/voice tests do not set `busy`, so fast repeated taps can overlap.
- `.allowBluetooth` may give a deprecation warning on newer SDKs.
- Foreground only. Route-change notices arrive after the change, so a brief speaker leak is possible.

## `channelAssignments` (v5)
Apple declares `[AVAudioSessionChannelDescription]?`; the count must equal the player's `numberOfChannels` (tones are mono, so one).
Current line: `channels?.first.map { [$0] }`. It differs from the earlier line only for an empty list, where `nil` means default routing.
If a port ever reports `0 ch`, do not trust that simultaneous-test result.

## Verification limits
`swiftc -parse` checks syntax only. SwiftUI, AVFoundation and UIKit types are checked only by the macOS build.
