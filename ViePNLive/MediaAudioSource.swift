import AVFoundation
import AudioToolbox

// Queue-confined decoder. PCM is paced by the AVPlayer clock and rebased onto capture timestamps.
final class MediaAudioSource {
    private var reader: AVAssetReader?
    private var output: AVAssetReaderTrackOutput?
    private var next: CMSampleBuffer?
    private var offset: CMTime?
    private(set) var hasAudio = false
    func open(_ url: URL) {
        close()
        let asset = AVURLAsset(url: url)
        guard let track = asset.tracks(withMediaType: .audio).first, let reader = try? AVAssetReader(asset: asset) else { return }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ])
        output.alwaysCopiesSampleData = true
        guard reader.canAdd(output) else { return }
        reader.add(output)
        guard reader.startReading() else { return }
        self.reader = reader; self.output = output
        next = output.copyNextSampleBuffer(); hasAudio = next != nil
    }
    func close() {
        reader?.cancelReading(); reader = nil; output = nil; next = nil; offset = nil; hasAudio = false
    }
    func drain(itemTime: CMTime, captureTime: CMTime, gain: Double, emit: (CMSampleBuffer) -> Void) {
        guard itemTime.isNumeric, captureTime.isNumeric, itemTime.seconds >= 0 else { return }
        if offset == nil { offset = CMTimeSubtract(captureTime, itemTime) }
        guard let offset, let output else { return }
        var count = 0
        while let sample = next, count < 100 {
            let sourceTime = CMSampleBufferGetPresentationTimeStamp(sample)
            guard sourceTime.isNumeric, CMTimeCompare(sourceTime, itemTime) <= 0 else { break }
            next = output.copyNextSampleBuffer(); count += 1
            // Drop stale samples after buffering or a clock jump rather than flooding RTMP.
            if itemTime.seconds - sourceTime.seconds > 0.35 { continue }
            var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 44100), presentationTimeStamp: CMTimeAdd(sourceTime, offset), decodeTimeStamp: .invalid)
            var adjusted: CMSampleBuffer?
            guard CMSampleBufferCreateCopyWithNewTiming(allocator: kCFAllocatorDefault, sampleBuffer: sample, sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleBufferOut: &adjusted) == noErr, let adjusted else { continue }
            emit(PCMControl.applyGain(adjusted, gain: gain))
        }
    }
}

// Non-destructive PCM gain for signed packed 16-bit and 32-bit float audio.
enum PCMControl {
    static func applyGain(_ sample: CMSampleBuffer, gain: Double) -> CMSampleBuffer {
        guard abs(gain - 1) > 0.001,
              let format = CMSampleBufferGetFormatDescription(sample),
              let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(format)?.pointee,
              asbd.mFormatID == kAudioFormatLinearPCM,
              asbd.mFormatFlags & kAudioFormatFlagIsBigEndian == 0,
              asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0,
              let source = CMSampleBufferGetDataBuffer(sample) else { return sample }
        let bytes = CMBlockBufferGetDataLength(source)
        guard bytes > 0 else { return sample }
        var data = Data(count: bytes)
        let read = data.withUnsafeMutableBytes { raw in CMBlockBufferCopyDataBytes(source, atOffset: 0, dataLength: bytes, destination: raw.baseAddress!) }
        guard read == kCMBlockBufferNoErr else { return sample }
        if asbd.mBitsPerChannel == 16 && asbd.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0 {
            data.withUnsafeMutableBytes { raw in
                let samples = raw.bindMemory(to: Int16.self)
                for i in samples.indices { samples[i] = Int16(max(-32768, min(32767, Double(samples[i]) * gain))) }
            }
        } else if asbd.mBitsPerChannel == 32 && asbd.mFormatFlags & kAudioFormatFlagIsFloat != 0 {
            data.withUnsafeMutableBytes { raw in
                let samples = raw.bindMemory(to: Float.self)
                for i in samples.indices { samples[i] = max(-1, min(1, samples[i] * Float(gain))) }
            }
        } else { return sample }
        var block: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(allocator: kCFAllocatorDefault, memoryBlock: nil, blockLength: bytes, blockAllocator: kCFAllocatorDefault, customBlockSource: nil, offsetToData: 0, dataLength: bytes, flags: 0, blockBufferOut: &block) == noErr, let block else { return sample }
        let write = data.withUnsafeBytes { raw in CMBlockBufferReplaceDataBytes(with: raw.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: bytes) }
        guard write == noErr else { return sample }
        var result: CMSampleBuffer?
        let count = CMSampleBufferGetNumSamples(sample)
        guard count > 0, bytes % count == 0 else { return sample }
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: CMTimeScale(asbd.mSampleRate)), presentationTimeStamp: CMSampleBufferGetPresentationTimeStamp(sample), decodeTimeStamp: .invalid)
        var size = bytes / count
        guard CMSampleBufferCreateReady(allocator: kCFAllocatorDefault, dataBuffer: block, formatDescription: format, sampleCount: count, sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleSizeEntryCount: 1, sampleSizeArray: &size, sampleBufferOut: &result) == noErr else { return sample }
        return result ?? sample
    }
}
