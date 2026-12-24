import SwiftUI

struct ContentView: View {
    @StateObject private var audio = AudioRouteManager()

    var body: some View {
        NavigationStack {
            List {
                Section("Current route") {
                    LabeledContent("Bluetooth output", value: audio.earbudName ?? "not in current route")
                    Text("Input: \(audio.inputs)")
                    Text("Output: \(audio.outputs)")
                    Text(audio.sessionInfo).font(.caption)
                    ProgressView(value: Double(max(0, min(1, (audio.micLevel + 60) / 60)))) {
                        Text("Microphone \(Int(audio.micLevel)) dB")
                    }
                }
                Section("Tests") {
                    button("Detect earbuds") { await audio.switchTo(.earbuds) }
                    button("Tone → earbuds") { await audio.testTone(.earbuds) }
                    button("Tone → iPhone speaker") { await audio.testTone(.speaker) }
                    button("Vietnamese voice → earbuds") { await audio.testSpeech(.earbuds) }
                    button("Spanish voice → speaker") { await audio.testSpeech(.speaker) }
                    button("Switch 20 times") { await audio.cycleTest() }
                    button("Try both outputs at once") { await audio.testSimultaneous() }
                    Button("Stop", role: .destructive) { audio.stopPlayback() }
                }
                Section("Diagnostics") {
                    ShareLink("Share report", item: audio.report)
                    ForEach(Array(audio.log.enumerated().reversed()), id: \.offset) { _, line in
                        Text(line).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("Route Lab")
        }
        .task { await audio.start() }
    }

    private func button(_ title: String, action: @escaping () async -> Void) -> some View {
        Button(title) { Task { await action() } }.disabled(audio.busy)
    }
}
