# Source review — Pocket Interpreter

## Review outcome
The project is a useful **audio-routing test prototype**, not a working translator. No Gemini/translation code is present. It has not yet been compiled or run on an iPhone, so no runtime behavior is verified.

## Changes made
- Removed the `info.path: Generated/Info.plist` reference from `project.yml`. The referenced file and directory were absent from the archive; XcodeGen can generate the Info.plist from the declared `info.properties`. This avoids a likely project-generation failure.
- Corrected README wording about `dualRoute` and `multiRoute`: `dualRoute` is iOS 26.2+, while this project targets iOS 18; Apple's docs state `.multiRoute` clears A2DP, so a Liberty 5 A2DP route should not be expected in that configuration.

## Findings / limitations
1. `switchTo(.earbuds)` and `switchTo(.speaker)` are sequential route changes. They do not establish simultaneous independent outputs.
2. The simultaneous test is only exploratory. Apple's `multiRoute` documentation describes eligible wired/USB routes; `allowBluetoothA2DP` is cleared for `.multiRoute`. The current test should be treated as a diagnostic attempt, not evidence that Bluetooth + speaker is supported.
3. The README's statement that `dualRoute` is unavailable on iPhone XS Max / iOS 18 is consistent with the API's iOS 26.2 availability.
4. The app does not perform speech recognition or translation. `AVSpeechSynthesizer` only speaks fixed test sentences.
5. `testSimultaneous()` attempts multiple `multiRoute` configurations and assigns player channels, but it cannot override platform route eligibility. If the OS doesn't expose both endpoints, the app cannot force them.
6. The app's microphone meter uses `AVAudioRecorder` to record to a temporary file and deletes it when stopped. This is a local diagnostic recording; it is not sent anywhere.
7. The GitHub workflow creates an unsigned IPA. AltStore must re-sign it during installation. A successful CI build is not proof that the app's audio routing works on the physical phone.
8. The bundle identifier is the placeholder `com.example.pocketinterpreter`; change it to a unique identifier before any signing/distribution workflow if needed.

## Recommended test order
1. Run GitHub Actions and confirm a successful Xcode build.
2. Install through AltStore.
3. Test the earbud route and confirm the UI reports `BluetoothA2DPOutput`.
4. Test the speaker route and confirm it reports `Built-In Speaker`.
5. Verify the input remains `MicrophoneBuiltIn` in both cases.
6. Only then run the 20-switch test.
7. Run simultaneous test last; if both outputs are not physically audible as intended, record it as unsupported on this phone rather than trying to force it with app code.

## References
- Apple AVAudioSession `dualRoute`: https://developer.apple.com/documentation/avfaudio/avaudiosession/mode-swift.struct/dualroute
- Apple AVAudioSession `multiRoute`: https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/multiroute
- Apple `allowBluetoothA2DP`: https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/allowbluetootha2dp
