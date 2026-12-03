import AppKit
import MeiniuTodoCore

/// Plays lightweight local audio cues for MeiniuTodo: synthesized warm
/// marimba/glass motifs in `.meiniuSignature` mode and cloned native macOS
/// system sounds in `.systemDefault` mode.
@MainActor
final class MeiniuSignatureSoundPlayer {
    private struct NoteSpec {
        let frequency: Double
        let startTime: Double
        let duration: Double
    }

    private struct CueRecipe {
        let notes: [NoteSpec]
        let baseVolume: Double

        var totalDuration: TimeInterval {
            notes.map { $0.startTime + $0.duration }.max() ?? 0
        }
    }

    private var activeSounds: [UUID: NSSound] = [:]
    private var cachedSignatureWAVs: [SessionSoundCue: (data: Data, duration: TimeInterval)] = [:]

    func play(
        cue: SessionSoundCue,
        mode: SessionSoundMode,
        volume: Double = 0.55
    ) {
        guard mode != .off else { return }

        let clampedVolume = max(0, min(1, volume))
        guard clampedVolume > 0 else { return }

        switch mode {
        case .off:
            return
        case .systemDefault:
            playSystemSound(for: cue, volume: clampedVolume)
        case .meiniuSignature:
            playSignatureSound(for: cue, volume: clampedVolume)
        }
    }

    private func playSystemSound(
        for cue: SessionSoundCue,
        volume: Double
    ) {
        let spec = Self.systemSoundSpec(for: cue)
        guard let template = NSSound(named: NSSound.Name(spec.name)),
              let sound = template.copy() as? NSSound else {
            return
        }

        sound.volume = Float(volume * spec.volumeScale)
        let lifetime = max(sound.duration, 0.35) + 0.15
        startSound(sound, lifetime: lifetime)
    }

    private func playSignatureSound(
        for cue: SessionSoundCue,
        volume: Double
    ) {
        let recipe = Self.signatureRecipe(for: cue)
        let asset = cachedSignatureWAV(for: cue, recipe: recipe)
        guard let sound = NSSound(data: asset.data) else { return }

        sound.volume = Float(volume * recipe.baseVolume)
        startSound(sound, lifetime: asset.duration + 0.15)
    }

    private func startSound(_ sound: NSSound, lifetime: TimeInterval) {
        let id = UUID()
        activeSounds[id] = sound
        sound.play()

        DispatchQueue.main.asyncAfter(deadline: .now() + lifetime) { [weak self] in
            self?.activeSounds[id] = nil
        }
    }

    private func cachedSignatureWAV(
        for cue: SessionSoundCue,
        recipe: CueRecipe
    ) -> (data: Data, duration: TimeInterval) {
        if let cached = cachedSignatureWAVs[cue] {
            return cached
        }
        let generated = (
            data: Self.synthesizeWAV(for: recipe),
            duration: recipe.totalDuration
        )
        cachedSignatureWAVs[cue] = generated
        return generated
    }

    private static func systemSoundSpec(
        for cue: SessionSoundCue
    ) -> (name: String, volumeScale: Double) {
        switch cue {
        case .startedManual:
            return ("Tink", 0.75)
        case .startedAutomatic:
            return ("Tink", 0.55)
        case .cancelled:
            return ("Pop", 0.65)
        case .completedStrong, .completedMedium:
            return ("Glass", 0.85)
        }
    }

    private static func signatureRecipe(for cue: SessionSoundCue) -> CueRecipe {
        switch cue {
        case .startedManual:
            return CueRecipe(
                notes: [
                    NoteSpec(frequency: 587.33, startTime: 0.000, duration: 0.11),
                    NoteSpec(frequency: 880.00, startTime: 0.075, duration: 0.18),
                ],
                baseVolume: 0.44
            )
        case .startedAutomatic:
            return CueRecipe(
                notes: [
                    NoteSpec(frequency: 880.00, startTime: 0.000, duration: 0.16),
                ],
                baseVolume: 0.24
            )
        case .cancelled:
            return CueRecipe(
                notes: [
                    NoteSpec(frequency: 440.00, startTime: 0.000, duration: 0.11),
                    NoteSpec(frequency: 329.63, startTime: 0.075, duration: 0.18),
                ],
                baseVolume: 0.36
            )
        case .completedStrong:
            return CueRecipe(
                notes: [
                    NoteSpec(frequency: 523.25, startTime: 0.000, duration: 0.16),
                    NoteSpec(frequency: 659.25, startTime: 0.115, duration: 0.16),
                    NoteSpec(frequency: 783.99, startTime: 0.230, duration: 0.28),
                ],
                baseVolume: 0.58
            )
        case .completedMedium:
            return CueRecipe(
                notes: [
                    NoteSpec(frequency: 523.25, startTime: 0.000, duration: 0.15),
                    NoteSpec(frequency: 659.25, startTime: 0.115, duration: 0.24),
                ],
                baseVolume: 0.46
            )
        }
    }

    private static func synthesizeWAV(for recipe: CueRecipe) -> Data {
        let sampleRate = 44_100.0
        let sampleCount = max(1, Int(ceil(recipe.totalDuration * sampleRate)))
        var mix = [Double](repeating: 0, count: sampleCount)

        for note in recipe.notes {
            let startIndex = Int(note.startTime * sampleRate)
            let noteSamples = Int(note.duration * sampleRate)
            let attackTime = min(0.012, note.duration * 0.2)
            let tailTime = min(0.025, note.duration * 0.25)
            let decayRate = 4.2 / max(note.duration, 0.01)

            for offset in 0..<noteSamples {
                let sampleIndex = startIndex + offset
                guard sampleIndex < mix.count else { break }

                let time = Double(offset) / sampleRate
                let attack = time < attackTime
                    ? 0.5 * (1 - cos(Double.pi * time / attackTime))
                    : 1.0
                let decay = exp(-decayRate * max(0, time - attackTime))
                let remaining = note.duration - time
                let tail = remaining < tailTime
                    ? 0.5 * (1 - cos(Double.pi * max(0, remaining) / tailTime))
                    : 1.0
                let envelope = attack * decay * tail

                let phase = 2 * Double.pi * note.frequency * time
                let fundamental = sin(phase)
                let secondHarmonic = sin(phase * 2) * 0.18 * exp(-1.5 * time / note.duration)
                let thirdHarmonic = sin(phase * 3) * 0.05 * exp(-3.0 * time / note.duration)
                let value = (fundamental + secondHarmonic + thirdHarmonic) * envelope * 0.28

                mix[sampleIndex] += value
            }
        }

        let pcmSamples = mix.map { sample in
            Int16(max(-1, min(1, sample)) * Double(Int16.max))
        }
        return makeWAV(samples: pcmSamples, sampleRate: Int(sampleRate))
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
