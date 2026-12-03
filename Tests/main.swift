import Foundation
precondition(songLessons.count == 40)
precondition(lessons.count == 89)
precondition(songLessons.allSatisfy { (2...4).contains(lessonMeter($0)) })
precondition(songLessons.filter { $0.id.hasSuffix("-concert") }.allSatisfy { $0.steps.contains { $0.notes.count >= 3 } })
precondition(Set(lessons.map(\.id)).count == lessons.count)
for l in lessons { precondition(!l.steps.isEmpty && l.bpm>0); for s in l.steps { precondition(s.beats>0 && !s.notes.isEmpty && Set(s.notes).count==s.notes.count && s.notes.allSatisfy{l.range.contains($0) && (21...108).contains($0)}) } }
print("Lessons: \(lessons.count), steps: \(lessons.map{$0.steps.count}.reduce(0,+)); distribution: \(levels.map{level in lessons.filter{$0.level==level}.count})")
let url=try StudioMIDI.export([.init(time:0,note:60,down:true),.init(time:0.5,note:60,down:false),.init(time:0.5,note:64,down:true),.init(time:1,note:64,down:false)],program:0,velocity:88,bpm:80)
let data=try Data(contentsOf:url); precondition(String(data:data.prefix(4),encoding:.ascii)=="MThd"); print("MIDI bytes: \(data.count) — \(url.path)")
