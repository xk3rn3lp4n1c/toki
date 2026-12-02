import Foundation
import AVFoundation

enum FocusSound: String, CaseIterable, Identifiable {
    case off
    case brownNoise
    case rain
    case ocean

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Off"
        case .brownNoise: return "Brown"
        case .rain: return "Rain"
        case .ocean: return "Ocean"
        }
    }

    var menuTitle: String {
        switch self {
        case .off: return "Off"
        case .brownNoise: return "Brown Noise"
        case .rain: return "Rain"
        case .ocean: return "Ocean"
        }
    }
}

/// Generates a short, seamlessly-looping noise bed for focus sessions.
/// Keeping the audio procedural means there are no external assets and it
/// works completely offline.
final class AmbiencePlayer {
    private var player: AVAudioPlayer?
    private var cachedData: [FocusSound: Data] = [:]

    @discardableResult
    func play(_ sound: FocusSound, volume: Double) -> Bool {
        guard sound != .off else {
            stop()
            return false
        }

        stop()

        do {
            let data = wavData(for: sound)
            let player = try AVAudioPlayer(data: data)
            player.numberOfLoops = -1
            player.volume = Float(min(max(volume, 0), 1))
            player.prepareToPlay()
            guard player.play() else { return false }
            self.player = player
            return true
        } catch {
            return false
        }
    }

    func stop() {
        player?.stop()
        player = nil
    }

    func setVolume(_ volume: Double) {
        player?.volume = Float(min(max(volume, 0), 1))
    }

    private func wavData(for sound: FocusSound) -> Data {
        if let data = cachedData[sound] { return data }
        let data = makeWAV(for: sound)
        cachedData[sound] = data
        return data
    }

    private func makeWAV(for sound: FocusSound) -> Data {
        let sampleRate = 22_050
        let seconds = 20
        let frameCount = sampleRate * seconds
        var samples = [Int16](repeating: 0, count: frameCount * 2)

        var seedLeft: UInt64 = 0x9E3779B97F4A7C15
        var seedRight: UInt64 = 0xD1B54A32D192ED03
        var brownLeft = 0.0
        var brownRight = 0.0
        var lowLeft = 0.0
        var lowRight = 0.0
        var dropLeft = 0.0
        var dropRight = 0.0

        func white(_ seed: inout UInt64) -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let value = (seed >> 40) & 0xFFFFFF
            return Double(value) / 8_388_608.0 - 1.0
        }

        for index in 0..<frameCount {
            let time = Double(index) / Double(sampleRate)
            let whiteLeft = white(&seedLeft)
            let whiteRight = white(&seedRight)
            var left = 0.0
            var right = 0.0

            switch sound {
            case .off:
                break

            case .brownNoise:
                brownLeft = (brownLeft + 0.02 * whiteLeft) / 1.02
                brownRight = (brownRight + 0.02 * whiteRight) / 1.02
                left = brownLeft * 3.2
                right = brownRight * 3.2

            case .rain:
                lowLeft = lowLeft * 0.9 + whiteLeft * 0.1
                lowRight = lowRight * 0.9 + whiteRight * 0.1

                let hissLeft = whiteLeft - lowLeft
                let hissRight = whiteRight - lowRight
                let flutter = 0.82 + 0.18 * sin(2 * .pi * 0.13 * time)

                if white(&seedLeft) > 0.9993 { dropLeft += 0.7 }
                if white(&seedRight) > 0.9993 { dropRight += 0.7 }
                dropLeft *= 0.994
                dropRight *= 0.994

                let dropSoundLeft = dropLeft * sin(2 * .pi * (620 + 280 * sin(time * 2.3)) * time)
                let dropSoundRight = dropRight * sin(2 * .pi * (670 + 260 * cos(time * 1.7)) * time)

                left = hissLeft * 0.16 * flutter + dropSoundLeft * 0.075
                right = hissRight * 0.16 * flutter + dropSoundRight * 0.075

            case .ocean:
                brownLeft = (brownLeft + 0.018 * whiteLeft) / 1.018
                brownRight = (brownRight + 0.018 * whiteRight) / 1.018
                let swell = 0.55 + 0.45 * sin(2 * .pi * 0.055 * time - .pi / 2)
                left = brownLeft * 3.0 * swell
                right = brownRight * 3.0 * swell
            }

            // A short fade keeps the loop seam from clicking.
            let fadeTime = 0.18
            let fade: Double
            if time < fadeTime {
                fade = time / fadeTime
            } else if time > Double(seconds) - fadeTime {
                fade = max(0, Double(seconds) - time) / fadeTime
            } else {
                fade = 1
            }

            left *= fade
            right *= fade

            samples[index * 2] = Int16(clamping: Int(left * 32_767))
            samples[index * 2 + 1] = Int16(clamping: Int(right * 32_767))
        }

        return encodeWAV(samples: samples, sampleRate: sampleRate, channels: 2)
    }

    private func encodeWAV(samples: [Int16], sampleRate: Int, channels: Int) -> Data {
        var data = Data()
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate * channels * Int(bitsPerSample) / 8)
        let blockAlign = UInt16(channels * Int(bitsPerSample) / 8)
        let dataSize = UInt32(samples.count * MemoryLayout<Int16>.size)

        func appendString(_ value: String) {
            data.append(contentsOf: value.utf8)
        }

        func appendUInt32(_ value: UInt32) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }

        func appendUInt16(_ value: UInt16) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }

        appendString("RIFF")
        appendUInt32(36 + dataSize)
        appendString("WAVE")
        appendString("fmt ")
        appendUInt32(16)
        appendUInt16(1)
        appendUInt16(UInt16(channels))
        appendUInt32(UInt32(sampleRate))
        appendUInt32(byteRate)
        appendUInt16(blockAlign)
        appendUInt16(bitsPerSample)
        appendString("data")
        appendUInt32(dataSize)

        samples.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            let raw = UnsafeRawPointer(base)
            data.append(raw.assumingMemoryBound(to: UInt8.self), count: buffer.count * MemoryLayout<Int16>.size)
        }

        return data
    }
}
