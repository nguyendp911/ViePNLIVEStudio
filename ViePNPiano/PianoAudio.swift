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
    private let pianoMixer = AVAudioMixerNode()
    private let vocalPlayer = AVAudioPlayerNode()
    private let vocalPitch = AVAudioUnitTimePitch()
    private var vocalFile: AVAudioFile?
    private var vocalStart = 0.0
    private var mixCapture: MixCapture?
    @Published var vocalVolume: Float = 0.85 { didSet { vocalPlayer.volume = vocalVolume } }
    @Published var vocalRate: Float = 1 { didSet { vocalPitch.rate = vocalRate } }
    @Published var vocalSemitones: Int = 0 { didSet { vocalPitch.pitch = Float(vocalSemitones * 100) } }
    private var click: AVAudioPlayer?
    @Published private(set) var error: String?
    private var loaded = false
    private var pressed = Set<Int>()
    private var sustained = Set<Int>()
    @Published var voice: UInt8 = 0 { didSet { if oldValue != voice { allOff(); loaded = false; prepare() } } }
    @Published var ambience: Float = 18 { didSet { reverb.wetDryMix = ambience } }
    @Published var velocity: Double = 88
    @Published var sustain = false { didSet { if !sustain { for n in sustained.subtracting(pressed) { stop(n) }; sustained.removeAll() } } }
    @Published var volume: Float = 0.85 { didSet { pianoMixer.outputVolume = volume } }
    init() {
        engine.attach(sampler); engine.attach(reverb); engine.attach(pianoMixer); engine.attach(vocalPlayer); engine.attach(vocalPitch)
        engine.connect(sampler, to: reverb, format: nil)
        engine.connect(reverb, to: pianoMixer, format: nil)
        engine.connect(pianoMixer, to: engine.mainMixerNode, format: nil)
        engine.connect(vocalPlayer, to: vocalPitch, format: nil)
        engine.connect(vocalPitch, to: engine.mainMixerNode, format: nil)
        vocalPlayer.volume = vocalVolume
        reverb.loadFactoryPreset(.mediumHall); reverb.wetDryMix = ambience
        pianoMixer.outputVolume = volume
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

    func loadVocal(_ url: URL) throws -> Double {
        vocalPlayer.stop()
        vocalFile = nil
        let file = try AVAudioFile(forReading:url)
        let rate = file.processingFormat.sampleRate
        guard rate > 0, file.length > 0, Double(file.length)/rate <= 1800 else {
            throw NSError(domain:"Vocal",code:2,userInfo:[NSLocalizedDescriptionKey:"Tệp rỗng hoặc dài hơn 30 phút."])
        }
        // Reconnect with source PCM format, including mono recordings.
        engine.stop()
        engine.disconnectNodeOutput(vocalPlayer)
        engine.disconnectNodeOutput(vocalPitch)
        engine.connect(vocalPlayer,to:vocalPitch,format:file.processingFormat)
        engine.connect(vocalPitch,to:engine.mainMixerNode,format:nil)
        vocalFile=file; vocalStart=0; prepare()
        guard engine.isRunning else { throw NSError(domain:"Vocal",code:3,userInfo:[NSLocalizedDescriptionKey:error ?? "Không khởi động được âm thanh"]) }
        return Double(file.length)/rate
    }
    func playVocal(at seconds:Double) {
        guard let file=vocalFile else { return }
        vocalPlayer.stop()
        prepare()
        guard engine.isRunning else { return }
        let rate=file.processingFormat.sampleRate
        let start=max(0,min(file.length-1,AVAudioFramePosition(seconds*rate)))
        let count=min(file.length-start,AVAudioFramePosition(UInt32.max))
        guard count>0 else { return }
        vocalStart=Double(start)/rate
        vocalPlayer.scheduleSegment(file,startingFrame:start,frameCount:AVAudioFrameCount(count),at:nil,completionHandler:nil)
        vocalPlayer.play()
    }
    func vocalPosition() -> Double? {
        guard vocalPlayer.isPlaying, let time=vocalPlayer.lastRenderTime, let position=vocalPlayer.playerTime(forNodeTime:time), position.sampleRate>0 else { return nil }
        return vocalStart+Double(position.sampleTime)/position.sampleRate
    }
    func stopVocal() { vocalPlayer.stop() }
    func startMixCapture() throws -> URL {
        _ = stopMixCapture()
        prepare()
        guard engine.isRunning else { throw NSError(domain:"Vocal",code:4,userInfo:[NSLocalizedDescriptionKey:"Audio engine chưa sẵn sàng"]) }
        let node=engine.mainMixerNode
        let format=node.outputFormat(forBus:0)
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("ViePN-Cover-\(UUID().uuidString).wav")
        let capture=try MixCapture(url:url,format:format)
        mixCapture=capture
        node.installTap(onBus:0,bufferSize:4096,format:format) { buffer,_ in capture.write(buffer) }
        return url
    }
    func stopMixCapture() -> String? {
        guard let capture=mixCapture else { return nil }
        engine.mainMixerNode.removeTap(onBus:0)
        mixCapture=nil
        return capture.close()
    }
}
private final class MixCapture: @unchecked Sendable {
    private let lock=NSLock()
    private var file:AVAudioFile?
    private var error:String?
    init(url:URL,format:AVAudioFormat) throws {
        file=try AVAudioFile(forWriting:url,settings:format.settings,commonFormat:format.commonFormat,interleaved:format.isInterleaved)
    }
    func write(_ buffer:AVAudioPCMBuffer) {
        lock.lock(); defer { lock.unlock() }
        do { try file?.write(from:buffer) } catch { self.error=error.localizedDescription }
    }
    func close() -> String? {
        lock.lock(); defer { lock.unlock() }
        file=nil; return error
    }
}
