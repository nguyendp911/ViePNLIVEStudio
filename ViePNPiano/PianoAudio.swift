import SwiftUI
import AVFoundation

struct PianoVoice: Identifiable, Hashable {
    let id: UInt8
    let title: String
    let detail: String
    static let library = [PianoVoice(id:0,title:"Concert Grand",detail:"Acoustic · cân bằng"), .init(id:1,title:"Bright Grand",detail:"Acoustic · sáng"), .init(id:2,title:"Electric Grand",detail:"Điện · sắc nét"), .init(id:4,title:"Stage Rhodes",detail:"Electric piano · mềm"), .init(id:5,title:"Digital EP",detail:"Electric piano · trong")]
}
@MainActor final class PianoAudio: ObservableObject {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private let reverb = AVAudioUnitReverb()
    private var click: AVAudioPlayer?
    @Published private(set) var error: String?
    private var loaded = false
    private var pressed = Set<Int>()
    private var sustained = Set<Int>()
    @Published var voice: UInt8 = 0 { didSet { if oldValue != voice { allOff(); loaded = false; prepare() } } }
    @Published var ambience: Float = 18 { didSet { reverb.wetDryMix = ambience } }
    @Published var velocity: Double = 88
    @Published var sustain = false { didSet { if !sustain { for n in sustained.subtracting(pressed) { stop(n) }; sustained.removeAll() } } }
    @Published var volume: Float = 0.85 { didSet { engine.mainMixerNode.outputVolume = volume } }
    init() {
        engine.attach(sampler); engine.attach(reverb)
        engine.connect(sampler, to: reverb, format: nil)
        engine.connect(reverb, to: engine.mainMixerNode, format: nil)
        reverb.loadFactoryPreset(.mediumHall); reverb.wetDryMix = ambience
        engine.mainMixerNode.outputVolume = volume
        if let url = Bundle.main.url(forResource: "click", withExtension: "wav") { click = try? AVAudioPlayer(contentsOf: url); click?.prepareToPlay() }
    }
    func prepare() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setPreferredIOBufferDuration(0.0058)
            try session.setActive(true)
            if !loaded {
                guard let url = Bundle.main.url(forResource: "TimGM6mb", withExtension: "sf2") else { throw NSError(domain: "Piano", code: 1, userInfo: [NSLocalizedDescriptionKey: "Thiếu ngân hàng âm thanh"]) }
                try sampler.loadSoundBankInstrument(at: url, program: voice, bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB), bankLSB: UInt8(kAUSampler_DefaultBankLSB))
                loaded = true
            }
            if !engine.isRunning { engine.prepare(); try engine.start() }
            error = nil
        } catch { self.error = error.localizedDescription }
    }
    func down(_ n: Int, velocity: UInt8? = nil) {
        guard (0...127).contains(n) else { return }
        if !engine.isRunning || !loaded { prepare() }
        guard engine.isRunning, loaded else { return }
        if sustained.contains(n) || pressed.contains(n) { stop(n); sustained.remove(n) }
        pressed.insert(n)
        sampler.startNote(UInt8(n), withVelocity: velocity ?? UInt8(self.velocity), onChannel: 0)
    }
    private func stop(_ n: Int) { sampler.stopNote(UInt8(n), onChannel: 0) }
    func up(_ n: Int) { guard pressed.remove(n) != nil else { return }; if sustain { sustained.insert(n) } else { stop(n) } }
    func allOff() { for n in pressed.union(sustained) { stop(n) }; pressed.removeAll(); sustained.removeAll() }
    func tick(accent: Bool) { click?.stop(); click?.currentTime = 0; click?.volume = accent ? 0.75 : 0.40; click?.play() }
}
