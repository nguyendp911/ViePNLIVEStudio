import Foundation
import AVFoundation

struct VocalNote: Sendable, Identifiable {
    let start:Double
    let end:Double
    let midi:Int
    var id:Double { start }
}
struct VocalAnalysis: Sendable {
    let peaks:[Float]
    let notes:[VocalNote]
    let duration:Double
}
enum VocalAnalyzer {
    // Offline monophonic pitch tracking, not a vocal separation model.
    static func analyze(_ url:URL) throws -> VocalAnalysis {
        let file=try AVAudioFile(forReading:url,commonFormat:.pcmFormatFloat32,interleaved:false)
        let rate=file.processingFormat.sampleRate
        let duration=Double(file.length)/rate
        guard duration>0, duration<=1800, rate>=8000, let buffer=AVAudioPCMBuffer(pcmFormat:file.processingFormat,frameCapacity:8192) else {
            throw NSError(domain:"Vocal",code:5,userInfo:[NSLocalizedDescriptionKey:"Không hỗ trợ tệp này"])
        }
        let strideBy=max(1,Int(rate/10000))
        let sr=rate/Double(strideBy)
        let window=Int(sr*0.075), hop=Int(sr*0.035)
        let minLag=max(2,Int(sr/1050)), maxLag=min(window/2,Int(sr/75))
        var samples=[Float](), peaks=Array(repeating:Float(0),count:320)
        var notes=[VocalNote](), pending:Int?, pendingStart=0.0, pendingEnd=0.0
        var frameOffset:Int64=0, nextTime=0.0
        func flush() {
            if let n=pending, pendingEnd-pendingStart>=0.095 {
                notes.append(.init(start:pendingStart,end:min(duration,pendingEnd),midi:n))
            }
            pending=nil
        }
        func estimate(_ x:ArraySlice<Float>) -> Int? {
            let v=Array(x)
            let mean=v.reduce(0,+)/Float(v.count)
            let z=v.map{$0-mean}
            let rms=sqrt(z.reduce(Float(0)){$0+$1*$1}/Float(z.count))
            guard rms>0.012, maxLag>minLag+2 else { return nil }
            var scores=Array(repeating:Float(0),count:maxLag+1)
            for lag in minLag...maxLag {
                var cross:Float=0, e1:Float=0, e2:Float=0
                for i in 0..<(window-maxLag) {
                    let p=z[i], q=z[i+lag]; cross+=p*q; e1+=p*p; e2+=q*q
                }
                scores[lag]=cross/sqrt(max(1e-12,e1*e2))
            }
            let best=scores[minLag...maxLag].max() ?? 0
            guard best>=0.72 else { return nil }
            let threshold=max(0.68,best*0.94)
            guard let lag=(minLag+1..<maxLag).first(where:{scores[$0]>=threshold && scores[$0]>=scores[$0-1] && scores[$0]>=scores[$0+1]}) else { return nil }
            let midi=Int((69+12*log2(sr/Double(lag)/440)).rounded())
            return (36...96).contains(midi) ? midi:nil
        }
        while file.framePosition<file.length {
            try Task.checkCancellation()
            try file.read(into:buffer)
            let count=Int(buffer.frameLength)
            guard count>0,let data=buffer.floatChannelData else { break }
            let channels=Int(buffer.format.channelCount)
            for i in 0..<count {
                let absolute=frameOffset+Int64(i)
                var value:Float=0
                for c in 0..<channels { value+=data[c][i] }
                value/=Float(max(1,channels))
                let bucket=min(peaks.count-1,Int(Double(absolute)/rate/duration*Double(peaks.count)))
                peaks[bucket]=max(peaks[bucket],abs(value))
                if absolute % Int64(strideBy)==0 { samples.append(value) }
            }
            frameOffset+=Int64(count)
            var consumed=0
            while samples.count-consumed>=window {
                let midi=estimate(samples[consumed..<(consumed+window)])
                let end=nextTime+Double(hop)/sr
                if midi != pending { flush(); pending=midi; pendingStart=nextTime }
                pendingEnd=end; nextTime=end; consumed+=hop
            }
            if consumed>0 { samples.removeFirst(consumed) }
        }
        flush()
        return VocalAnalysis(peaks:peaks,notes:notes,duration:duration)
    }
}
