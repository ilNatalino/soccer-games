import AVFoundation
import Observation

/// What the game plays, at the same moments as the site's `src/sound.ts`.
enum Cue: Equatable {
    /// The submit's tac, then one flip per tile `stagger` ms apart, with a ding on correct letters.
    case flips([Feedback], stagger: Double)
    case stopFlips
    case cheer
    case groan
    /// Two short blasts and a long one; a full 11/11 adds the roar.
    case whistle(perfect: Bool)
    /// A trophy's pop-up opens; the site has no trophies.
    case trophy
}

/// The tac, flips and dings synthesised like the site's Web Audio ones, and the CC0 files of `public/sounds/`.
@Observable final class Sounds {
    static let shared = Sounds()
    static let key = "missing-xi:suoni"
    static let rate = 44_100.0

    private(set) var on: Bool
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var flipping: AVAudioPlayerNode?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        on = defaults.object(forKey: Self.key) as? Bool ?? true
    }

    func toggle() {
        on.toggle()
        defaults.set(on, forKey: Self.key)
        if on { play(Self.tac) }
    }

    func play(_ cue: Cue) {
        guard on else { return }
        switch cue {
        case let .flips(feedback, stagger): flipping = play(Self.mix([(Self.tac, 0, 1), (Self.flips(feedback, stagger: stagger), 0, 1)]))
        case .stopFlips: flipping?.stop()
        case .cheer: play(Self.mix([(Self.clip("yeah"), 0, 0.5)]))
        case .groan: play(Self.mix([(Self.clip("ohhh"), 0, 0.5)]))
        case let .whistle(perfect):
            let whistle = Self.clip("fischio"), blast = Array(whistle.prefix(Int(0.22 * Self.rate)))
            play(Self.mix([(blast, 0, 0.6), (blast, 0.32, 0.6), (whistle, 0.64, 0.6)] + (perfect ? [(Self.clip("boato"), 1.1, 0.45)] : [])))
        case .trophy: play(Self.trophy)
        }
    }

    @discardableResult private func play(_ samples: [Float]) -> AVAudioPlayerNode? {
        guard on, !samples.isEmpty, let engine = running(),
              let format = AVAudioFormat(standardFormatWithSampleRate: Self.rate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else { return nil }
        buffer.frameLength = buffer.frameCapacity
        for (i, sample) in samples.enumerated() { buffer.floatChannelData![0][i] = sample }
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak engine] _ in
            DispatchQueue.main.async { engine?.detach(node) }
        }
        node.play()
        return node
    }

    /// Started on the first sound, and again after an interruption; with no audio the game goes on in silence.
    private func running() -> AVAudioEngine? {
        if engine == nil {
            // .ambient follows the silent switch and lets other apps' music go on.
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            let engine = AVAudioEngine()
            _ = engine.mainMixerNode
            self.engine = engine
        }
        guard let engine else { return nil }
        if !engine.isRunning { try? engine.start() }
        return engine.isRunning ? engine : nil
    }

    // MARK: - Samples

    /// The site's `tone`: an oscillator at `volume` that fades exponentially to silence over `length` seconds.
    static func tone(_ wave: (Double) -> Double, frequency: Double, volume: Double, length: Double) -> [Float] {
        (0..<Int(length * rate)).map { i in
            let t = Double(i) / rate
            return Float(wave((frequency * t).truncatingRemainder(dividingBy: 1)) * volume * pow(0.0001 / volume, t / length))
        }
    }

    static let square: (Double) -> Double = { $0 < 0.5 ? 1 : -1 }
    static let triangle: (Double) -> Double = { 1 - 4 * abs($0 - 0.5) }
    static let sine: (Double) -> Double = { sin(2 * .pi * $0) }

    static let tac = tone(square, frequency: 1700, volume: 0.03, length: 0.03)

    /// Three quick rising notes (C, E, G), the last left ringing; high enough to come through the cheer and the roar.
    static let trophy = mix([
        (tone(sine, frequency: 1047, volume: 0.14, length: 0.3), 0, 1),
        (tone(sine, frequency: 1319, volume: 0.14, length: 0.3), 0.09, 1),
        (tone(sine, frequency: 1568, volume: 0.16, length: 0.8), 0.18, 1),
    ])

    static func flips(_ feedback: [Feedback], stagger: Double) -> [Float] {
        let flip = tone(triangle, frequency: 220, volume: 0.06, length: 0.05)
        let ding = tone(sine, frequency: 1320, volume: 0.12, length: 0.25)
        return mix(feedback.enumerated().flatMap { index, result in
            let at = Double(index) * stagger / 1000
            return [(flip, at, Float(1))] + (result == .correct ? [(ding, at, Float(1))] : [])
        })
    }

    /// Adds each part at its start time (seconds) and volume.
    static func mix(_ parts: [(samples: [Float], at: Double, volume: Float)]) -> [Float] {
        let starts = parts.map { Int($0.at * rate) }
        var out = [Float](repeating: 0, count: zip(parts, starts).map { $0.samples.count + $1 }.max() ?? 0)
        for (part, start) in zip(parts, starts) {
            for (i, sample) in part.samples.enumerated() { out[start + i] += sample * part.volume }
        }
        return out
    }

    private static var clips: [String: [Float]] = [:]

    /// A file of `public/sounds/`, decoded once; empty if it is missing or not 44.1 kHz mono.
    static func clip(_ name: String) -> [Float] {
        if let clip = clips[name] { return clip }
        var samples: [Float] = []
        if let url = Bundle.main.url(forResource: name, withExtension: "m4a"),
           let file = try? AVAudioFile(forReading: url),
           file.processingFormat.sampleRate == rate, file.processingFormat.channelCount == 1,
           let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
           (try? file.read(into: buffer)) != nil {
            samples = Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
        }
        clips[name] = samples
        return samples
    }
}
