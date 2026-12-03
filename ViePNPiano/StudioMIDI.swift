import Foundation
struct StudioEvent { let time:Double; let note:Int; let down:Bool }
enum StudioMIDI {
    static func export(_ events:[StudioEvent],program:UInt8,velocity:UInt8,bpm:Int) throws -> URL {
        func be(_ value:UInt32,_ count:Int)->[UInt8] { (0..<count).reversed().map{ UInt8((value >> ($0*8)) & 255) } }
        func vlq(_ value:UInt32)->[UInt8] { var v=value; var bytes=[UInt8(v & 127)]; v >>= 7; while v>0 { bytes.insert(UInt8(v & 127)|128,at:0); v >>= 7 }; return bytes }
        let tempo=UInt32(60_000_000/bpm); var track:[UInt8]=[0,0xFF,0x51,3]; track += be(tempo,3); track += [0,0xC0,program]; var previous:UInt32=0
        for e in events { let tick=max(previous,UInt32(min(268435455.0,max(0,(e.time*Double(bpm)*480/60).rounded())))); track += vlq(tick-previous)+[e.down ? 0x90:0x80,UInt8(e.note),e.down ? velocity:0]; previous=tick }
        track += [0,0xFF,0x2F,0]
        var bytes=Array("MThd".utf8); bytes += be(6,4); bytes += be(0,2); bytes += be(1,2); bytes += be(480,2); bytes += Array("MTrk".utf8); bytes += be(UInt32(track.count),4); bytes += track
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("ViePN-\(UUID().uuidString.prefix(8)).mid"); try Data(bytes).write(to:url,options:.atomic); return url
    }
}
