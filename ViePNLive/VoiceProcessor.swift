import AVFoundation
import AudioToolbox

// Causal per-channel high-pass, compressor and gate for supported packed PCM microphone samples.
final class VoiceProcessor {
    private var previousInput: [Float] = []
    private var previousOutput: [Float] = []
    private var envelope: [Float] = []
    private var previousPreset = ""
    func process(_ sample: CMSampleBuffer, gain: Double, preset: String) -> CMSampleBuffer {
        guard preset != "Clean" else { previousPreset = ""; return PCMControl.applyGain(sample, gain: gain) }
        guard let format = CMSampleBufferGetFormatDescription(sample),
              let desc = CMAudioFormatDescriptionGetStreamBasicDescription(format)?.pointee,
              desc.mFormatID == kAudioFormatLinearPCM,
              desc.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0,
              desc.mFormatFlags & kAudioFormatFlagIsBigEndian == 0,
              let src = CMSampleBufferGetDataBuffer(sample) else { return PCMControl.applyGain(sample, gain: gain) }
        let channels = Int(desc.mChannelsPerFrame), length = CMBlockBufferGetDataLength(src)
        guard channels > 0, channels <= 8, length > 0, desc.mSampleRate > 0 else { return sample }
        if previousPreset != preset || previousInput.count != channels {
            previousPreset = preset; previousInput = Array(repeating: 0, count: channels); previousOutput = previousInput; envelope = previousInput
        }
        let alpha = Float(exp(-2 * Double.pi * 100 / desc.mSampleRate))
        let release = Float(exp(-1 / (desc.mSampleRate * 0.08)))
        func processValue(_ x: Float, channel: Int) -> Float {
            let input = x.isFinite ? x : 0
            let hp = alpha * (previousOutput[channel] + input - previousInput[channel])
            previousInput[channel] = input; previousOutput[channel] = hp
            envelope[channel] = max(abs(hp), envelope[channel] * release)
            let env = envelope[channel]
            var y = hp
            if preset == "Clarity" || preset == "Broadcast" { y *= min(1, env / 0.012) }
            if preset == "Broadcast" && env > 0.16 { y *= pow(0.16/env, 0.65) * 1.6 }
            return max(-1, min(1, y * Float(gain)))
        }
        var data = Data(count: length)
        guard data.withUnsafeMutableBytes({ CMBlockBufferCopyDataBytes(src, atOffset: 0, dataLength: length, destination: $0.baseAddress!) }) == noErr else { return sample }
        if desc.mBitsPerChannel == 16 && desc.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0 {
            data.withUnsafeMutableBytes { raw in
                let p = raw.bindMemory(to: Int16.self)
                for i in p.indices { p[i] = Int16(max(-32768,min(32767,processValue(Float(p[i])/32768, channel: i % channels)*32768))) }
            }
        } else if desc.mBitsPerChannel == 32 && desc.mFormatFlags & kAudioFormatFlagIsFloat != 0 {
            data.withUnsafeMutableBytes { raw in
                let p = raw.bindMemory(to: Float.self)
                for i in p.indices { p[i] = processValue(p[i], channel: i % channels) }
            }
        } else { return PCMControl.applyGain(sample, gain: gain) }
        var block: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(allocator: kCFAllocatorDefault, memoryBlock: nil, blockLength: length, blockAllocator: kCFAllocatorDefault, customBlockSource: nil, offsetToData: 0, dataLength: length, flags: 0, blockBufferOut: &block) == noErr, let block else { return sample }
        guard data.withUnsafeBytes({ CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: length) }) == noErr else { return sample }
        let n = CMSampleBufferGetNumSamples(sample)
        guard n > 0, length % n == 0 else { return sample }
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: CMTimeScale(desc.mSampleRate)), presentationTimeStamp: CMSampleBufferGetPresentationTimeStamp(sample), decodeTimeStamp: .invalid)
        var size = length / n; var result: CMSampleBuffer?
        guard CMSampleBufferCreateReady(allocator: kCFAllocatorDefault, dataBuffer: block, formatDescription: format, sampleCount: n, sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleSizeEntryCount: 1, sampleSizeArray: &size, sampleBufferOut: &result) == noErr else { return sample }
        return result ?? sample
    }
}
