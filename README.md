# Pocket Interpreter — audio routing prototype

## 1. Feasibility report
Target: iPhone XS Max, iOS 18, Soundcore Liberty 5.

| Question | Verdict |
|---|---|
| Earbuds and speaker as two independent outputs at the same time | Not expected to work |
| Alternate between earbuds and speaker, iPhone mic for both | Expected to work; verify with this app |

- **dualRoute** (built-in mic/speaker plus a second two-way device) is an iOS 26.2 API. The iPhone XS Max is limited to iOS 18, so this mode is unavailable on the target phone.
- **multiRoute** can route distinct streams to multiple eligible ports, but Apple documents examples such as USB plus wired headphones. It does not provide a general per-player Bluetooth output selector.
- **Important:** Apple documents that `.multiRoute` implicitly clears `.allowBluetoothA2DP`; A2DP earbuds therefore should not be expected to appear as a multiRoute output. The simultaneous test is diagnostic only, not a promise that Bluetooth + built-in speaker can work.
- **A2DP**: output only, good quality. Used for Vietnamese playback, with the iPhone mic as input.
- **HFP**: two-way, lower quality, and uses the earbud mic. Not used.
- **Bluetooth LE Audio**: the Liberty 5 specifications available for this review list SBC, AAC and LDAC, not LC3. Do not assume it exposes a Bluetooth LE Audio route to iOS.
- **LDAC**: iOS does not use LDAC for this route; expect a supported iOS codec such as AAC or SBC.
- No public API picks an output per audio player on iOS in normal categories; the app's session has one route.

## 2. Recommended architecture: half-duplex, one session, route switched per turn
    Spanish turn:    iPhone mic -> recognize es -> translate -> [earbud route] -> Vietnamese voice
    Vietnamese turn: iPhone mic -> recognize vi -> translate -> [speaker route] -> Spanish voice

- Earbud route: `.playAndRecord`, `[.allowBluetoothA2DP]`. Speaker route: `.playAndRecord`, `[.defaultToSpeaker]` + speaker override. These are sequential route configurations, not simultaneous independent outputs.
- Queue translated sentences; only one plays at a time.
- Ignore mic input while the app is speaking, or it will translate its own voice (mainly from the speaker).
- Choose the direction with two large buttons at first. Automatic language detection adds errors and delay.
- Before Vietnamese playback, confirm every output is Bluetooth; stop on any route change.

## 3. Folder structure
    PocketInterpreter/
      .github/workflows/build.yml   cloud build of the unsigned IPA
      project.yml                   XcodeGen project definition (no .xcodeproj to maintain on Windows)
      App/PocketInterpreterApp.swift
      App/AudioRouteManager.swift   session, routing, tests, diagnostics
      App/ToneFactory.swift         test tones
      App/ContentView.swift         UI

## 4. Build from Windows
Xcode needs macOS, so GitHub's macOS runner builds the app.
1. Install Git, create an empty GitHub repository (private is fine; macOS minutes use more of the free quota).
2. In PowerShell, inside the unzipped folder:

       git init
       git add .
       git commit -m "Route prototype"
       git branch -M main
       git remote add origin https://github.com/YOUR_USER/YOUR_REPO.git
       git push -u origin main

3. GitHub -> Actions -> "Build unsigned IPA" -> wait for the green check.
4. Download the artifact `PocketInterpreter-ipa` and unzip it to get the `.ipa`.
If it fails, copy the first `error:` lines from the log. This code has not been compiled in this review environment; a successful GitHub Actions build is still required.

## 5. Install with AltStore Classic
1. Install iTunes and iCloud (the downloads from Apple, not Microsoft Store) and AltServer from altstore.io.
2. Connect the iPhone by USB, tap Trust, enable Wi-Fi sync in iTunes.
3. AltServer tray icon -> Install AltStore -> your iPhone. Sign in with your Apple ID.
4. iPhone: Settings -> General -> VPN & Device Management -> trust your Apple ID.
5. Settings -> Privacy & Security -> Developer Mode -> On, then restart.
6. Put the `.ipa` in iCloud Drive or Files. AltStore -> My Apps -> + -> select it.
7. With a free Apple ID the app expires after 7 days; refresh in AltStore with AltServer running on the same Wi-Fi.

## 6. Testing
Setup: earbuds in, connected in iOS Settings; disconnect them from other devices (multipoint); no call active; media volume about 50%.

| Step | Pass condition |
|---|---|
| Detect earbuds | Output is `BluetoothA2DPOutput`, input is `MicrophoneBuiltIn` |
| Tone -> earbuds | Low tone in earbuds, silence from phone |
| Tone -> speaker | High tone from phone only, silence in earbuds |
| Speak into the iPhone in both states | Meter moves; covering the iPhone mic (not the earbuds) lowers it |
| Both voices | Correct language on correct device |
| Switch 20 times | 20/20; note average and max ms |
| Try both outputs at once | Expected: no. If it says both ports listed, judge by ear |
| Remove earbuds during a Vietnamese phrase | Stops; note any leak from the speaker |

Then tap **Share report** and send it back.

## 7. Limitations and fallbacks
- No simultaneous independent playback: speech from one direction waits for the other.
- Each switch costs time (measured by the app); the first syllable may clip. Fallback: longer lead-in.
- Route-change notifications arrive after the change, so a very short leak on earbud removal cannot be ruled out.
- The other person's speech is picked up by the phone: hold it toward them.
- If A2DP + built-in mic fails: use `.playback` (no mic) while speaking to the earbuds, then switch back to record.
- If switching is too slow: show Spanish as large text for the other person, or keep the speaker route and show Vietnamese as text.
- If you truly need both at once: an iPhone that runs iOS 26.2+ with dualRoute (test the Liberty 5 there too), or a second device.

