import AVFoundation
import Foundation

/// Живой уровень микрофона для реакции ауры и глаз на голос.
/// Слушает параллельно с движком распознавания (CoreAudio это позволяет).
final class AudioLevelMonitor: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let lock = NSLock()
    private var envelope: Double = 0
    private var running = false

    /// Огибающая громкости 0…1: быстрая атака, плавный спад.
    var level: Double {
        lock.lock()
        defer {
            lock.unlock()
        }
        return envelope
    }

    func start() {
        guard !running else {
            return
        }
        running = true

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            running = false
            return
        }

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self, let data = buffer.floatChannelData?[0] else {
                return
            }
            let frames = Int(buffer.frameLength)
            guard frames > 0 else {
                return
            }
            var sum: Float = 0
            var count = 0
            var i = 0
            while i < frames {
                let v = data[i]
                sum += v * v
                count += 1
                i += 4
            }
            let rms = sqrt(Double(sum) / Double(max(count, 1)))
            let instant = min(1.0, rms * 16)

            self.lock.lock()
            if instant > self.envelope {
                self.envelope = self.envelope * 0.35 + instant * 0.65
            } else {
                self.envelope *= 0.92
            }
            self.lock.unlock()
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            running = false
        }
    }

    func stop() {
        guard running else {
            return
        }
        running = false
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        lock.lock()
        envelope = 0
        lock.unlock()
    }
}
