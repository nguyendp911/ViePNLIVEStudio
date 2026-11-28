@preconcurrency import AVFoundation
import UIKit
import Speech

final class CaptureEngine: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let queue = DispatchQueue(label: "vn.viepn.capture", qos: .userInitiated)
    private let session = AVCaptureSession()
    private let video = AVCaptureVideoDataOutput()
    private let audio = AVCaptureAudioDataOutput()
    private let renderer = FrameRenderer()
    private let recorder = ReplayRecorder()
    private lazy var ring = InstantReplay(queue: queue)
    private var input: AVCaptureDeviceInput?
    private var settings = StudioSettings()
    private var sink: AsyncStream<CMSampleBuffer>.Continuation?
    private var lastPreview = 0.0
    private var lastAudioMeter = 0.0
    private var player: AVPlayer?
    private var playerOutput: AVPlayerItemVideoOutput?
    private var lastMedia: CVPixelBuffer?
    private let mediaAudio = MediaAudioSource()
    private let voiceProcessor = VoiceProcessor()
    private var mediaRestarting = false
    private var mediaEnded = false
    private var lastAudioPTS = CMTime.invalid
    private var speechRequest: SFSpeechAudioBufferRecognitionRequest?
    private var speechTask: SFSpeechRecognitionTask?
    private let speech = SFSpeechRecognizer(locale: Locale(identifier: "vi-VN"))
    private var caption = ""
    var onPreview: ((UIImage) -> Void)?
    var onMeter: ((Float) -> Void)?
    func configure() async throws {
        guard await AVCaptureDevice.requestAccess(for: .video), await AVCaptureDevice.requestAccess(for: .audio) else { throw StudioError.denied }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            queue.async {
                do {
                    if self.session.isRunning { continuation.resume(); return }
                    let av = AVAudioSession.sharedInstance()
                    try av.setCategory(.playAndRecord, mode: .videoRecording, options: [.defaultToSpeaker, .allowBluetooth])
                    try av.setActive(true)
                    try self.setup(); self.session.startRunning()
                    guard self.session.isRunning else { throw StudioError.captureFailed }
                    continuation.resume()
                } catch { continuation.resume(throwing: error) }
            }
        }
    }
    private func setup() throws {
        session.beginConfiguration(); defer { session.commitConfiguration() }
        session.inputs.forEach { session.removeInput($0) }; session.outputs.forEach { session.removeOutput($0) }; input = nil
        if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
        try attachCamera(front: settings.cameraFront)
        guard let mic = AVCaptureDevice.default(for: .audio) else { throw StudioError.captureFailed }
        let micInput = try AVCaptureDeviceInput(device: mic)
        guard session.canAddInput(micInput), session.canAddOutput(video), session.canAddOutput(audio) else { throw StudioError.captureFailed }
        session.addInput(micInput)
        video.alwaysDiscardsLateVideoFrames = true
        video.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        video.setSampleBufferDelegate(self, queue: queue); audio.setSampleBufferDelegate(self, queue: queue)
        session.addOutput(video); session.addOutput(audio); orient()
    }
    private func attachCamera(front: Bool) throws {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: front ? .front : .back) else { throw StudioError.noCamera }
        let next = try AVCaptureDeviceInput(device: device)
        let old = input
        if let old { session.removeInput(old) }
        guard session.canAddInput(next) else { if let old, session.canAddInput(old) { session.addInput(old) }; throw StudioError.captureFailed }
        session.addInput(next); input = next
        if (try? device.lockForConfiguration()) != nil {
            if device.activeFormat.videoSupportedFrameRateRanges.contains(where: { $0.minFrameRate <= 30 && $0.maxFrameRate >= 30 }) {
                device.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30); device.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
            }
            device.unlockForConfiguration()
        }
    }
    private func orient() {
        guard let c = video.connection(with: .video) else { return }
        if c.isVideoOrientationSupported { c.videoOrientation = .portrait }
        if c.isVideoMirroringSupported { c.automaticallyAdjustsVideoMirroring = false; c.isVideoMirrored = false }
    }
    func update(_ value: StudioSettings) {
        queue.async {
            let old = self.settings; self.settings = value
            if old.mediaURL != value.mediaURL || old.scene != value.scene || old.originalMediaAudio != value.originalMediaAudio { self.configureMedia() }
            if old.instantReplay != value.instantReplay { self.ring.setEnabled(value.instantReplay && self.sink != nil) }
            if old.captions != value.captions { if value.captions { self.startSpeech() } else { self.stopSpeech() } }
        }
    }
    private func configureMedia() {
        player?.pause(); player = nil; playerOutput = nil; lastMedia = nil; mediaAudio.close(); mediaRestarting = false; mediaEnded = false
        guard settings.scene == .media, let url = settings.mediaURL else { return }
        let item = AVPlayerItem(url: url)
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
        item.add(output); let p = AVPlayer(playerItem: item); p.isMuted = true
        playerOutput = output; player = p; if settings.originalMediaAudio { mediaAudio.open(url) }; p.play()
    }
    private func mediaFrame() -> CVPixelBuffer? {
        guard let player, let output = playerOutput else { return nil }
        let time = output.itemTime(forHostTime: CACurrentMediaTime())
        if output.hasNewPixelBuffer(forItemTime: time), let buf = output.copyPixelBuffer(forItemTime: time, itemTimeForDisplay: nil) { lastMedia = buf }
        if let item = player.currentItem, item.duration.isNumeric, CMTimeCompare(player.currentTime(), item.duration) >= 0 {
            if settings.mediaLoop, !mediaRestarting, let url = settings.mediaURL {
                mediaRestarting = true; lastMedia = nil; mediaAudio.close()
                player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self, weak player] finished in
                    self?.queue.async {
                        guard let self, let player, self.player === player else { return }
                        if finished { if self.settings.originalMediaAudio { self.mediaAudio.open(url) }; player.play() }
                        self.mediaRestarting = false
                    }
                }
            } else if !settings.mediaLoop && !mediaEnded { mediaEnded = true; player.pause(); lastMedia = nil; mediaAudio.close() }
        }
        return lastMedia
    }
    private func startSpeech() {
        stopSpeech()
        guard SFSpeechRecognizer.authorizationStatus() == .authorized, let speech, speech.isAvailable, speech.supportsOnDeviceRecognition else {
            DispatchQueue.main.async { NotificationCenter.default.post(name: .replayError, object: "Phụ đề tiếng Việt offline không khả dụng trên thiết bị hoặc chưa được cấp quyền.") }; return
        }
        let request = SFSpeechAudioBufferRecognitionRequest(); request.requiresOnDeviceRecognition = true; request.shouldReportPartialResults = true; speechRequest = request
        speechTask = speech.recognitionTask(with: request) { [weak self] result, error in
            self?.queue.async {
                guard let self, self.speechRequest === request else { return }
                if let result { self.caption = result.bestTranscription.formattedString }
                if error != nil || result?.isFinal == true { self.stopSpeech(); if self.settings.captions && error == nil { self.startSpeech() } }
            }
        }
    }
    private func stopSpeech() { let req = speechRequest; speechRequest = nil; req?.endAudio(); speechTask?.cancel(); speechTask = nil; caption = "" }
    func flip(to front: Bool) async throws {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            queue.async { self.session.beginConfiguration(); defer { self.session.commitConfiguration() }
                do { try self.attachCamera(front: front); self.settings.cameraFront = front; self.orient(); c.resume() }
                catch { c.resume(throwing: error) }
            }
        }
    }
    func setSink(_ value: AsyncStream<CMSampleBuffer>.Continuation?) async {
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in queue.async {
            if value != nil && self.sink == nil { self.lastAudioPTS = .invalid; self.recorder.begin(); if self.settings.scene == .media { self.configureMedia() } }
            if value == nil { self.recorder.finish(); self.ring.setEnabled(false) }
            else { self.ring.setEnabled(self.settings.instantReplay) }
            self.sink = value; c.resume()
        } }
    }
    func saveReplay(seconds: Int) { queue.async { self.ring.save(seconds: seconds) } }
    func shutdown() { queue.async { self.sink?.finish(); self.sink = nil; self.recorder.finish(); self.ring.setEnabled(false); self.stopSpeech(); self.player?.pause(); self.mediaAudio.close(); if self.session.isRunning { self.session.stopRunning() }; try? AVAudioSession.sharedInstance().setActive(false) } }
    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = ProcessInfo.processInfo.systemUptime
        if output === video {
            let shouldPreview = now - lastPreview > 0.09
            if shouldPreview { lastPreview = now }
            var effective = settings
            if settings.thermalGuard && ProcessInfo.processInfo.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue { effective.backgroundBlur = false; effective.softness = 0; effective.faceLight = 0; effective.autoFraming = false; ring.setEnabled(false) }
            else if sink != nil { ring.setEnabled(settings.instantReplay) }
            let media = settings.scene == .media ? mediaFrame() : nil
            guard let (frame, thumbnail) = renderer.render(sample, media: media, settings: effective, caption: caption, preview: shouldPreview) else { return }
            if let thumbnail { onPreview?(thumbnail) }
            if let sink {
                sink.yield(frame); recorder.append(frame, isVideo: true); ring.append(frame, video: true)
                if settings.scene == .media, settings.originalMediaAudio, !mediaRestarting, let player {
                    mediaAudio.drain(itemTime: player.currentTime(), captureTime: CMSampleBufferGetPresentationTimeStamp(sample), gain: settings.mediaGain) { self.emitAudio($0) }
                }
            }
        } else if output === audio {
            if now - lastAudioMeter > 0.10 {
                lastAudioMeter = now
                let power = connection.audioChannels.first?.averagePowerLevel ?? -80
                onMeter?(settings.micMuted ? 0 : min(1, max(0, pow(10, power / 20) * 4)))
            }
            if !settings.micMuted {
                speechRequest?.appendAudioSampleBuffer(sample)
                if !(settings.scene == .media && settings.originalMediaAudio && mediaAudio.hasAudio) { emitAudio(voiceProcessor.process(sample, gain: settings.micGain, preset: settings.voicePreset)) }
            }
        }
    }
    private func emitAudio(_ sample: CMSampleBuffer) {
        guard let sink else { return }; let pts = CMSampleBufferGetPresentationTimeStamp(sample)
        guard pts.isNumeric, !lastAudioPTS.isNumeric || CMTimeCompare(pts, lastAudioPTS) > 0 else { return }
        lastAudioPTS = pts; sink.yield(sample); recorder.append(sample, isVideo: false); ring.append(sample, video: false)
    }
}
