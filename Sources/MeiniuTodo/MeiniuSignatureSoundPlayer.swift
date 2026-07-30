import AppKit
import MeiniuTodoCore

/// Generates the small Meiniu motif in memory so the app does not ship a
/// copied third-party sound asset. Notifications remain the only owner of the
/// system-default sound; this player is used only for the explicit signature
/// mode.
@MainActor
final class MeiniuSignatureSoundPlayer {
    private var activeSounds: [UUID: NSSound] = [:]

    func play(
        for intensity: SessionFeedbackIntensity,
        volume: Double = 0.55
    ) {
        guard intensity == .strongest || intensity == .medium,
              let sound = NSSound(
                  data: Self.wavData(for: intensity)
              ) else {
            return
        }

        let id = UUID()
        let baseVolume = intensity == .strongest ? 0.55 : 0.42
        sound.volume = Float(max(0, min(1, volume))) * Float(baseVolume)
        activeSounds[id] = sound
        sound.play()

        let lifetime = intensity == .strongest ? 0.72 : 0.42
        DispatchQueue.main.asyncAfter(deadline: .now() + lifetime) {
            [weak self] in
            self?.activeSounds[id] = nil
        }
    }

    private static func wavData(
        for intensity: SessionFeedbackIntensity
    ) -> Data {
        let sampleRate = 44_100.0
        let notes: [Double] = intensity == .strongest
            ? [523.25, 659.25, 783.99]
            : [523.25, 659.25]
        let noteDuration = intensity == .strongest ? 0.18 : 0.14
        let gap = intensity == .strongest ? 0.015 : 0.01
        let totalDuration = Double(notes.count) * noteDuration
            + Double(notes.count - 1) * gap
        let sampleCount = Int(totalDuration * sampleRate)
        var samples = [Int16](repeating: 0, count: sampleCount)

        var cursor = 0.0
        for frequency in notes {
            let start = Int(cursor * sampleRate)
            let length = Int(noteDuration * sampleRate)
            for offset in 0..<length where start + offset < samples.count {
                let time = Double(offset) / sampleRate
                let attack = min(1, time / 0.018)
                let release = min(1, (noteDuration - time) / 0.045)
                let envelope = max(0, min(attack, release))
                let fundamental = sin(2 * Double.pi * frequency * time)
                let fifth = sin(2 * Double.pi * frequency * 2 * time) * 0.16
                let value = (fundamental + fifth) * envelope * 0.28
                samples[start + offset] = Int16(
                    max(-1, min(1, value)) * Double(Int16.max)
                )
            }
            cursor += noteDuration + gap
        }

        return makeWAV(samples: samples, sampleRate: Int(sampleRate))
    }

    private static func makeWAV(
        samples: [Int16],
        sampleRate: Int
    ) -> Data {
        let byteCount = samples.count * MemoryLayout<Int16>.size
        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        appendLittleEndian(UInt32(36 + byteCount), to: &data)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8))
        appendLittleEndian(UInt32(16), to: &data)
        appendLittleEndian(UInt16(1), to: &data)
        appendLittleEndian(UInt16(1), to: &data)
        appendLittleEndian(UInt32(sampleRate), to: &data)
        appendLittleEndian(UInt32(sampleRate * 2), to: &data)
        appendLittleEndian(UInt16(2), to: &data)
        appendLittleEndian(UInt16(16), to: &data)
        data.append(contentsOf: Array("data".utf8))
        appendLittleEndian(UInt32(byteCount), to: &data)
        for sample in samples {
            appendLittleEndian(UInt16(bitPattern: sample), to: &data)
        }
        return data
    }

    private static func appendLittleEndian<T: FixedWidthInteger>(
        _ value: T,
        to data: inout Data
    ) {
        var littleEndian = value.littleEndian
        withUnsafeBytes(of: &littleEndian) { bytes in
            data.append(contentsOf: bytes)
        }
    }
}
