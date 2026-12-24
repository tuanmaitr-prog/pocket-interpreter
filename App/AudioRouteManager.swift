import AVFoundation
import Combine
import UIKit

enum OutputTarget: String {
    case earbuds = "Earbuds"
    case speaker = "iPhone speaker"
}

@MainActor
final class AudioRouteManager: ObservableObject {
    @Published var inputs = "-"
    @Published var outputs = "-"
    @Published var sessionInfo = "-"
    @Published var earbudName: String?
    @Published var micLevel: Float = -160
    @Published var busy = false
    @Published var log: [String] = []

    private let session = AVAudioSession.sharedInstance()
    private let synthesizer = AVSpeechSynthesizer()
    private var players: [AVAudioPlayer] = []
    private var recorder: AVAudioRecorder?
    private var meter: Timer?
    private var observers: Set<AnyCancellable> = []
    private var guardEarbuds = false

    private let bluetooth: Set<AVAudioSession.Port> = [.bluetoothA2DP, .bluetoothHFP, .bluetoothLE]

    init() {
        let center = NotificationCenter.default
        center.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in self?.routeChanged(note) }
            .store(in: &observers)
        center.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.stopPlayback(); self?.add("Audio interruption") }
            .store(in: &observers)
    }

    func start() async {
        let granted = await AVAudioApplication.requestRecordPermission()
        add("iOS \(UIDevice.current.systemVersion), mic permission: \(granted)")
        for code in ["vi-VN", "es-MX"] {
            add("Voice \(code): \(AVSpeechSynthesisVoice(language: code)?.name ?? "NOT AVAILABLE")")
        }
        do { try configure(.earbuds); startMeter() }
        catch { add("Setup failed: \(error.localizedDescription)") }
    }

    // MARK: Routing

    private func configure(_ target: OutputTarget) throws {
        switch target {
        case .earbuds:
            // A2DP only (no HFP option), so the microphone stays on the iPhone.
            try session.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP])
        case .speaker:
            // No Bluetooth options, so the earbuds are not an eligible route.
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        }
        try session.setActive(true)
        try session.overrideOutputAudioPort(target == .speaker ? .speaker : .none)
        if let mic = session.availableInputs?.first(where: { $0.portType == .builtInMic }) {
            try session.setPreferredInput(mic)
        }
        refresh()
    }

    private func matches(_ target: OutputTarget) -> Bool {
        let ports = session.currentRoute.outputs.map(\.portType)
        guard !ports.isEmpty else { return false }
        switch target {
        case .earbuds: return ports.allSatisfy { bluetooth.contains($0) }
        case .speaker: return ports.allSatisfy { $0 == .builtInSpeaker }
        }
    }

    /// Switches route and waits up to 3 s for iOS to report it. Returns milliseconds, or nil.
    @discardableResult
    func switchTo(_ target: OutputTarget) async -> Int? {
        stopPlayback()
        let begin = Date()
        do { try configure(target) }
        catch { add("\(target.rawValue) failed: \(error.localizedDescription)"); return nil }
        while !matches(target) {
            if Date().timeIntervalSince(begin) > 3 {
                add("\(target.rawValue): route NOT obtained. Now: \(outputs)")
                return nil
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        refresh()
        startMeter()
        let ms = Int(Date().timeIntervalSince(begin) * 1000)
        add("\(target.rawValue) OK in \(ms) ms: \(outputs); input: \(inputs)")
        return ms
    }

    // MARK: Tests

    func testTone(_ target: OutputTarget) async {
        guard await switchTo(target) != nil, matches(target) else { return }
        guardEarbuds = target == .earbuds
        play(ToneFactory.wav(frequency: target == .earbuds ? 440 : 880))
    }

    func testSpeech(_ target: OutputTarget) async {
        guard await switchTo(target) != nil, matches(target) else { return }
        guardEarbuds = target == .earbuds
        let vietnamese = target == .earbuds
        let utterance = AVSpeechUtterance(string: vietnamese
            ? "Xin chào. Đây là bản dịch tiếng Việt."
            : "Hola. Esta es la traducción al español.")
        utterance.voice = AVSpeechSynthesisVoice(language: vietnamese ? "vi-VN" : "es-MX")
        utterance.preUtteranceDelay = 0.3
        synthesizer.speak(utterance)
    }

    func cycleTest() async {
        busy = true
        defer { busy = false }
        var times: [Int] = []
        for i in 0..<20 {
            if let ms = await switchTo(i % 2 == 0 ? .speaker : .earbuds) { times.append(ms) }
            try? await Task.sleep(for: .milliseconds(500))
        }
        let average = times.isEmpty ? 0 : times.reduce(0, +) / times.count
        add("CYCLE: \(times.count)/20 correct, average \(average) ms, max \(times.max() ?? 0) ms")
    }

    /// Asks multiRoute for both devices and, only if iOS grants both, plays two tones at once.
    func testSimultaneous() async {
        busy = true
        defer { busy = false }
        stopPlayback()
        stopMeter()
        let attempts: [(String, AVAudioSession.CategoryOptions)] =
            [("no options", []), ("A2DP", [.allowBluetoothA2DP]), ("HFP", [.allowBluetooth])]
        var found = false
        for (name, options) in attempts {
            do {
                try session.setActive(false, options: .notifyOthersOnDeactivation)
                try session.setCategory(.multiRoute, mode: .default, options: options)
                try session.setActive(true)
                try? await Task.sleep(for: .seconds(1))
                refresh()
                let ports = session.currentRoute.outputs
                add("multiRoute (\(name)) outputs: \(outputs)")
                guard let bt = ports.first(where: { bluetooth.contains($0.portType) }),
                      let speaker = ports.first(where: { $0.portType == .builtInSpeaker })
                else { continue }
                found = true
                play(ToneFactory.wav(frequency: 440, seconds: 4), channels: bt.channels)
                play(ToneFactory.wav(frequency: 880, seconds: 4), channels: speaker.channels)
                add("Both ports listed. LISTEN: low tone in earbuds only, high tone on speaker only?")
                break
            } catch {
                add("multiRoute (\(name)) error: \(error.localizedDescription)")
            }
        }
        if !found {
            add("RESULT: no multiRoute attempt exposed Bluetooth and speaker together")
            await switchTo(.earbuds)
        }
    }

    // MARK: Playback, metering, diagnostics

    private func play(_ data: Data, channels: [AVAudioSessionChannelDescription]? = nil) {
        do {
            let player = try AVAudioPlayer(data: data)
            player.channelAssignments = channels.map { Array($0.prefix(1)) }
            players.append(player)
            if !player.play() { add("Player did not start") }
        } catch { add("Playback error: \(error.localizedDescription)") }
    }

    func stopPlayback() {
        guardEarbuds = false
        players.forEach { $0.stop() }
        players.removeAll()
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func routeChanged(_ note: Notification) {
        // Privacy guard: never let earbud audio fall through to the loudspeaker.
        if guardEarbuds && !matches(.earbuds) {
            stopPlayback()
            add("Earbud route lost: playback stopped")
        }
        refresh()
        let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
        add("Route change (reason \(reason)): \(outputs)")
    }

    private func startMeter() {
        stopMeter()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("meter.caf")
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM,
                                       AVSampleRateKey: 16_000, AVNumberOfChannelsKey: 1]
        recorder = try? AVAudioRecorder(url: url, settings: settings)
        recorder?.isMeteringEnabled = true
        if recorder?.record() != true { add("Mic capture did not start") }
        meter = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.recorder?.updateMeters()
                self?.micLevel = self?.recorder?.averagePower(forChannel: 0) ?? -160
            }
        }
    }

    private func stopMeter() {
        meter?.invalidate()
        recorder?.stop()
        recorder?.deleteRecording()
        recorder = nil
    }

    func refresh() {
        func describe(_ ports: [AVAudioSessionPortDescription]) -> String {
            ports.isEmpty ? "none" : ports
                .map { "\($0.portName) [\($0.portType.rawValue), \($0.channels?.count ?? 0) ch]" }
                .joined(separator: " + ")
        }
        let route = session.currentRoute
        inputs = describe(route.inputs)
        outputs = describe(route.outputs)
        earbudName = route.outputs.first(where: { bluetooth.contains($0.portType) })?.portName
        sessionInfo = "\(session.category.rawValue), options \(session.categoryOptions.rawValue), \(Int(session.sampleRate)) Hz, latency \(Int(session.outputLatency * 1000)) ms"
    }

    private func add(_ line: String) {
        log.append("\(Date().formatted(date: .omitted, time: .standard))  \(line)")
    }

    var report: String {
        "Inputs: \(inputs)\nOutputs: \(outputs)\nSession: \(sessionInfo)\n\n" + log.joined(separator: "\n")
    }
}
