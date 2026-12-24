import Foundation

enum ToneFactory {
    /// Mono 16-bit WAV built in memory, so no audio assets are needed.
    /// The leading silence gives a sleeping Bluetooth link time to wake up.
    static func wav(frequency: Double, seconds: Double = 2, leadIn: Double = 0.3) -> Data {
        let rate = 44_100
        let lead = Int(leadIn * Double(rate))
        let total = lead + Int(seconds * Double(rate))
        var data = Data()
        func text(_ s: String) { data.append(contentsOf: s.utf8) }
        func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { data.append(contentsOf: $0) } }
        func u16(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { data.append(contentsOf: $0) } }
        text("RIFF"); u32(36 + total * 2); text("WAVEfmt ")
        u32(16); u16(1); u16(1); u32(rate); u32(rate * 2); u16(2); u16(16)
        text("data"); u32(total * 2)
        for i in 0..<total {
            let value = i < lead ? 0 : sin(2 * .pi * frequency * Double(i) / Double(rate)) * 0.4
            u16(Int(UInt16(bitPattern: Int16(value * Double(Int16.max)))))
        }
        return data
    }
}
