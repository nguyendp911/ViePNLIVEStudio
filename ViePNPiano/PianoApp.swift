import SwiftUI
import UIKit

@main struct ViePNPianoApp: App {
    @StateObject private var audio = PianoAudio()
    @Environment(\.scenePhase) private var phase
    var body: some Scene { WindowGroup { HomeView().environmentObject(audio).preferredColorScheme(.dark).onAppear { audio.prepare() }.onChange(of: phase) { p in if p != .active { audio.allOff() } else { audio.prepare() } } } }
}
let ink = Color(red:0.045,green:0.052,blue:0.063)
let panel = Color(red:0.105,green:0.118,blue:0.135)
let gold = Color(red:0.91,green:0.78,blue:0.57)
let mint = Color(red:0.28,green:0.77,blue:0.70)

struct HomeView: View {
    @EnvironmentObject var audio: PianoAudio
    @AppStorage("piano.scores") private var saved = Data()
    @State private var filter = "Tất cả"
    @State private var query = ""
    private var scores: [String:Int] { (try? JSONDecoder().decode([String:Int].self,from:saved)) ?? [:] }
    var body: some View {
        TabView {
            NavigationStack { ScrollView { VStack(alignment:.leading,spacing:20) {
                VStack(alignment:.leading,spacing:10) { Text("VIEPN  /  MUSIC STUDIO").font(.caption.weight(.semibold)).tracking(3).foregroundStyle(gold); Text("Chạm vào\nâm nhạc.").font(.system(size:45,weight:.semibold,design:.serif)); Text("Học piano theo từng nốt, từng nhịp và từng bước tiến.").foregroundStyle(.secondary); HStack { Text("\(scores.values.filter{$0>=80}.count)/\(lessons.count) bài đạt 80+").font(.subheadline.bold()); Spacer(); Image(systemName:"music.note.list").foregroundStyle(gold) }; ProgressView(value:Double(scores.values.filter{$0>=80}.count),total:Double(lessons.count)).tint(gold) }.padding(22).background(LinearGradient(colors:[panel,ink],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:24))
                if let error=audio.error { Text("Âm thanh: \(error)").font(.caption).foregroundStyle(.orange) }
                HStack { Image(systemName:"magnifyingglass").foregroundStyle(gold); TextField("Tìm bài học, gam, hợp âm",text:$query).autocorrectionDisabled() }.padding(13).background(panel,in:RoundedRectangle(cornerRadius:14))
                ScrollView(.horizontal,showsIndicators:false) { HStack { ForEach(["Tất cả"]+levels,id:\.self) { item in Button { filter=item } label:{ Text(item).font(.subheadline.weight(.semibold)).padding(.horizontal,15).padding(.vertical,10).foregroundStyle(filter==item ? Color.black : gold).background(filter==item ? gold : panel,in:Capsule()) }.buttonStyle(.plain) } } }
                ForEach(levels.filter{filter=="Tất cả" || $0==filter},id:\.self) { level in VStack(alignment:.leading,spacing:10) { Text(level).font(.title2.bold()); ForEach(lessons.filter{$0.level==level && (query.isEmpty || "\($0.title) \($0.detail)".localizedCaseInsensitiveContains(query))}) { lesson in NavigationLink { PracticeView(lesson:lesson) { value in var new=scores; new[lesson.id]=max(value,new[lesson.id] ?? 0); if let data=try? JSONEncoder().encode(new) { saved=data } } } label: { HStack(spacing:14) { ZStack { RoundedRectangle(cornerRadius:13).fill(gold.opacity(0.12)).frame(width:46,height:46); Image(systemName:"music.note").foregroundStyle(gold) }; VStack(alignment:.leading,spacing:5) { Text(lesson.title).font(.headline); Text(lesson.detail).font(.caption).foregroundStyle(.secondary) }; Spacer(); if let score=scores[lesson.id] { Text("\(score)%").font(.caption.bold()).foregroundStyle(mint) }; Image(systemName:"chevron.right").font(.caption).foregroundStyle(.secondary) }.padding(13).background(panel,in:RoundedRectangle(cornerRadius:16)) }.buttonStyle(.plain) } } }
            }.padding(18) }.background(ink).navigationTitle("Học piano").navigationBarTitleDisplayMode(.inline) }.tabItem { Label("Học",systemImage:"book.closed") }
            NavigationStack { FreePlayView() }.tabItem { Label("Piano",systemImage:"pianokeys") }
            NavigationStack { ScrollView { VStack(alignment:.leading,spacing:16) { Text("Hành trình của bạn").font(.largeTitle.bold()); Text("\(scores.count) / \(lessons.count) bài đã hoàn thành").foregroundStyle(.secondary); ForEach(lessons) { l in HStack { VStack(alignment:.leading) { Text(l.title); Text(l.level).font(.caption).foregroundStyle(.secondary) }; Spacer(); Text(scores[l.id].map{"\($0)%"} ?? "Chưa tập").foregroundStyle(scores[l.id] == nil ? Color.secondary : mint) }.padding(12).background(panel,in:RoundedRectangle(cornerRadius:12)) }; Button("Xóa tiến độ",role:.destructive) { saved=Data() } }.padding(20) }.background(ink).navigationTitle("Tiến độ") }.tabItem { Label("Tiến độ",systemImage:"chart.bar.xaxis") }
        }.tint(gold)
    }
}

struct FreePlayView: View {
    @EnvironmentObject var audio: PianoAudio
    @State private var octave=4
    @State private var twoOctaves=false
    @State private var showNames=true
    @State private var bpm=80.0
    @State private var metro=false
    @State private var beat=0
    @State private var meter=4
    @State private var history:[Int]=[]
    @State private var settings=false
    @State private var recording=false
    @State private var playback=false
    @State private var events:[StudioEvent]=[]
    @State private var startTime=0.0
    @State private var exportURL:URL?
    @State private var recordError:String?
    @State private var recordedHeld=Set<Int>()
    @State private var recordVoice:UInt8=0
    @State private var recordVelocity:UInt8=88
    private func capture(_ n:Int, down:Bool) {
        if down { audio.down(n) } else { audio.up(n) }
        if recording {
            if down { guard recordedHeld.insert(n).inserted else { return } } else { guard recordedHeld.remove(n) != nil else { return } }
            events.append(StudioEvent(time:ProcessInfo.processInfo.systemUptime-startTime,note:n,down:down))
        }
    }
    private func finishRecording() {
        guard recording else { return }
        let t=ProcessInfo.processInfo.systemUptime-startTime
        for n in recordedHeld.sorted() { events.append(.init(time:t,note:n,down:false)) }
        recordedHeld.removeAll(); recording=false
        do { exportURL=try StudioMIDI.export(events,program:recordVoice,velocity:recordVelocity,bpm:80) } catch { recordError=error.localizedDescription }
    }
    @Environment(\.scenePhase) private var phase
    var body: some View {
        GeometryReader { geo in
            VStack(spacing:12) {
                HStack { VStack(alignment:.leading) { Text(PianoVoice.library.first{$0.id==audio.voice}?.title ?? "Concert Grand").font(.title2.bold()); Text("\(noteName((octave+1)*12)) – \(noteName((octave+1)*12+(twoOctaves ? 24 : 12)))").font(.caption).foregroundStyle(.secondary) }; Spacer(); Button { settings=true } label:{ Image(systemName:"slider.horizontal.3") }; Button { showNames.toggle() } label:{ Image(systemName:showNames ? "textformat.abc" : "textformat") }; Button { audio.sustain.toggle() } label:{ Image(systemName:"waveform.path") }.tint(audio.sustain ? mint : gold).disabled(recording || playback) }
                HStack { Button { if octave>1 { octave-=1 } } label:{ Image(systemName:"minus.circle") }; Text("Quãng \(octave)").font(.subheadline.monospacedDigit()); Button { if octave<(twoOctaves ? 5 : 6) { octave+=1 } } label:{ Image(systemName:"plus.circle") }; Spacer(); Toggle("2 quãng",isOn:$twoOctaves).toggleStyle(.switch).fixedSize().onChange(of:twoOctaves) { v in if v && octave>5 { octave=5 } } }
                HStack { Button { metro.toggle(); beat=0 } label:{ Label("\(Int(bpm)) BPM",systemImage:metro ? "pause.circle.fill" : "metronome") }; Slider(value:$bpm,in:40...180,step:1); HStack(spacing:4) { ForEach(0..<meter) { i in Circle().fill(metro && i==beat ? gold : Color.gray.opacity(0.4)).frame(width:7,height:7) } } }
                if geo.size.height>430 { Text(history.suffix(8).map(noteName).joined(separator:"  ·  ")).font(.caption.monospaced()).foregroundStyle(mint).lineLimit(1).frame(height:20) }
                HStack(spacing:16) {
                    Button { if recording { finishRecording() } else { audio.allOff(); audio.sustain=false; events=[]; exportURL=nil; recordedHeld.removeAll(); recordVoice=audio.voice; recordVelocity=UInt8(audio.velocity); startTime=ProcessInfo.processInfo.systemUptime; recording=true } } label:{ Label(recording ? "Dừng thu" : "Thu MIDI",systemImage:recording ? "stop.circle.fill" : "record.circle").foregroundStyle(.red) }.disabled(playback)
                    Button { if playback { playback=false; audio.allOff() } else { audio.allOff(); audio.sustain=false; audio.voice=recordVoice; playback=true } } label:{ Label(playback ? "Dừng" : "Phát lại",systemImage:playback ? "stop.fill" : "play.fill") }.disabled(recording || events.isEmpty)
                    Spacer(); if let url=exportURL { ShareLink(item:url) { Image(systemName:"square.and.arrow.up") } }
                }.font(.caption.weight(.semibold)).padding(10).background(panel,in:RoundedRectangle(cornerRadius:12))
                PianoKeyboard(range:((octave+1)*12)...((octave+1)*12+(twoOctaves ? 24 : 12)),showNames:showNames,onDown:{ n in capture(n,down:true); history.append(n); if history.count>30 { history.removeFirst() } },onUp:{ capture($0,down:false) }).allowsHitTesting(!playback).frame(maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:8))
                HStack { Image(systemName:"speaker.wave.2"); Slider(value:$audio.volume,in:0...1); Button("Ngắt tiếng") { finishRecording(); playback=false; audio.allOff() }.font(.caption) }
            }.padding(12)
        }.background(ink).navigationTitle("Chơi tự do").navigationBarTitleDisplayMode(.inline)
        .task(id:metro) { while metro && !Task.isCancelled { audio.tick(accent:beat==0); try? await Task.sleep(nanoseconds:UInt64(60/bpm*1e9)); if Task.isCancelled { break }; beat=(beat+1)%meter } }
        .sheet(isPresented:$settings) { NavigationStack { Form { Section("Nhịp") { Picker("Số phách mỗi ô",selection:$meter) { ForEach([2,3,4,6],id:\.self) { Text("\($0)/4").tag($0) } }.onChange(of:meter) { _ in beat=0 } }; Section("Âm sắc") { Picker("Nhạc cụ",selection:$audio.voice) { ForEach(PianoVoice.library) { v in Text(v.title+" · "+v.detail).tag(v.id) } }.disabled(recording || playback) }; Section("Không gian & lực đánh") { Text("Độ vang \(Int(audio.ambience))%"); Slider(value:$audio.ambience,in:0...65); Text("Velocity \(Int(audio.velocity))/127"); Slider(value:$audio.velocity,in:20...127,step:1).disabled(recording || playback) } }.navigationTitle("Piano Studio").toolbar { ToolbarItem(placement:.confirmationAction) { Button("Xong") { settings=false } } } }.presentationDetents([.medium,.large]) }
        .task(id:playback) { guard playback else { return }; var previous=0.0; for event in events { try? await Task.sleep(nanoseconds:UInt64(max(0,event.time-previous)*1e9)); if Task.isCancelled || !playback { break }; if event.down { audio.down(event.note,velocity:recordVelocity) } else { audio.up(event.note) }; previous=event.time }; if !Task.isCancelled { audio.allOff(); playback=false } }
        .alert("Không thể xuất MIDI",isPresented:Binding(get:{recordError != nil},set:{if !$0 {recordError=nil}})) { Button("Đóng") { recordError=nil } } message:{ Text(recordError ?? "") }
        .onDisappear { finishRecording(); playback=false; metro=false; audio.allOff() }.onChange(of:phase) { p in if p != .active { finishRecording(); playback=false; metro=false; audio.allOff() } }
    }
}

struct PracticeView: View {
    let lesson:Lesson
    let onFinish:(Int)->Void
    @EnvironmentObject var audio:PianoAudio
    @Environment(\.scenePhase) private var phase
    @State private var index=0
    @State private var mistakes=0
    @State private var rhythmErrors=0
    @State private var timingTotal=0
    @State private var timingGood=0
    @State private var held=Set<Int>()
    @State private var lastTime:TimeInterval?
    @State private var feedback="Bắt đầu bằng phím được tô vàng."
    @State private var mode="Từng nốt"
    @State private var notation="Nốt rơi"
    @State private var showKeyNames=true
    @State private var demoStarted=0.0
    @State private var fresh=Set<Int>()
    @State private var bpm:Double=60
    @State private var demo=false
    @State private var demoIndex:Int?=nil
    @State private var complete=false
    @State private var finalScore=0
    @State private var metro=false
    @State private var beat=0
    private var meter:Int { lesson.id=="p6" ? 3:4 }
    private var step:PianoStep? { index<lesson.steps.count ? lesson.steps[index] : nil }
    private var targets:Set<Int> { if demo,let i=demoIndex { return Set(lesson.steps[i].notes) }; return Set(step?.notes ?? []) }
    private var accuracy:Int { let total=lesson.steps.reduce(0){$0+$1.notes.count}; return Int((100*Double(total)/Double(max(1,total+mistakes))).rounded()) }
    private var rhythm:Int { timingTotal==0 ? 100 : Int((100*Double(timingGood)/Double(timingTotal)).rounded()) }
    var body: some View {
        GeometryReader { geo in
            VStack(spacing:10) {
                HStack { Text(lesson.level.uppercased()).font(.caption.bold()).tracking(2).foregroundStyle(gold); Spacer(); Text("\(index)/\(lesson.steps.count)").font(.caption.monospacedDigit()) }
                ProgressView(value:Double(index),total:Double(lesson.steps.count)).tint(gold)
                if geo.size.height>480 { Text(lesson.instruction).font(.footnote).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading).fixedSize(horizontal:false,vertical:true) }
                Picker("Chế độ",selection:$mode) { Text("Từng nốt").tag("Từng nốt"); Text("Đúng nhịp").tag("Đúng nhịp") }.pickerStyle(.segmented).onChange(of:mode) { _ in reset() }
                HStack { Button { if demo { demo=false; demoIndex=nil; audio.allOff() } else { reset(); metro=false; audio.sustain=false; demo=true } } label:{ Label(demo ? "Dừng mẫu" : "Nghe mẫu",systemImage:demo ? "stop.fill" : "play.fill") }; Spacer(); Button { metro.toggle(); beat=0 } label:{ Image(systemName:metro ? "pause.circle.fill" : "metronome") }; Text("\(Int(bpm)) BPM").font(.caption.monospacedDigit()); Slider(value:$bpm,in:40...160,step:1).frame(width:78).disabled(demo || index>0); Button { reset() } label:{ Image(systemName:"arrow.counterclockwise") } }.font(.subheadline)
                VStack(spacing:5) { Text(demo ? "ĐANG NGHE MẪU" : complete ? "HOÀN THÀNH" : "NỐT TIẾP THEO").font(.caption.bold()).tracking(1.5).foregroundStyle(.secondary); Text(demo ? (demoIndex.map{lesson.steps[$0].label} ?? "♪") : step?.label ?? "Tuyệt vời!").font(.system(size:geo.size.width>500 ? 28:23,weight:.bold)).foregroundStyle(gold).lineLimit(1).minimumScaleFactor(0.55); if let step,!demo { Text("\(step.beats.formatted()) phách"+(step.fingers.isEmpty ? "" : "  •  Ngón \(step.fingers)")).font(.caption).foregroundStyle(.secondary) }; Text(feedback).font(.caption).foregroundStyle(mint).lineLimit(1) }.frame(maxWidth:.infinity).padding(10).background(panel,in:RoundedRectangle(cornerRadius:16))
                if geo.size.height>440 {
                    HStack { Picker("Hiển thị",selection:$notation) { Text("Nốt rơi").tag("Nốt rơi"); Text("Khuông nhạc").tag("Khuông nhạc"); Text("Thẻ nốt").tag("Thẻ nốt") }.pickerStyle(.segmented); Button { showKeyNames.toggle() } label:{ Image(systemName:showKeyNames ? "textformat.abc" : "eye.slash") }.accessibilityLabel("Tên phím") }
                    if notation=="Nốt rơi" { FallingLane(lesson:lesson,index:demoIndex ?? index,demo:demo,start:demoStarted,bpm:bpm).frame(height:min(150,geo.size.height*0.22)) }
                    else if notation=="Khuông nhạc" { StaffPanel(lesson:lesson,index:demoIndex ?? index).frame(height:140) }
                    else { NoteStrip(lesson:lesson,index:demoIndex ?? index) }
                }
                PianoKeyboard(range:lesson.range,targets:targets,showNames:showKeyNames,onDown:noteDown,onUp:{ n in held.remove(n); fresh.remove(n); audio.up(n) }).allowsHitTesting(!demo).frame(maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:8))
                HStack { Text("Lỗi nốt: \(mistakes)"); Spacer(); if mode=="Đúng nhịp" { Text("Đúng nhịp: \(timingGood)/\(timingTotal)") }; Spacer(); Text("Vàng: nốt cần chơi") }.font(.caption2).foregroundStyle(.secondary)
            }.padding(12)
        }.background(ink).navigationTitle(lesson.title).navigationBarTitleDisplayMode(.inline)
        .onAppear { bpm=Double(lesson.bpm); audio.sustain=false }
        .onDisappear { demo=false; metro=false; audio.allOff() }
        .onChange(of:phase) { p in if p != .active { demo=false; metro=false; demoIndex=nil; audio.allOff(); held.removeAll(); fresh.removeAll(); lastTime=nil } }
        .task(id:demo) { guard demo else { return }; for (i,s) in lesson.steps.enumerated() { if Task.isCancelled || !demo { break }; demoIndex=i; demoStarted=ProcessInfo.processInfo.systemUptime; for n in s.notes { audio.down(n,velocity:88) }; let duration=60/bpm*s.beats; try? await Task.sleep(nanoseconds:UInt64(duration*0.86*1e9)); for n in s.notes { audio.up(n) }; if Task.isCancelled { break }; try? await Task.sleep(nanoseconds:UInt64(duration*0.14*1e9)) }; if !Task.isCancelled { demoIndex=nil; demo=false; feedback="Đến lượt bạn chơi!" } }
        .task(id:metro) { while metro && !Task.isCancelled { audio.tick(accent:beat==0); try? await Task.sleep(nanoseconds:UInt64(60/bpm*1e9)); if Task.isCancelled { break }; beat=(beat+1)%meter } }
        .alert("Hoàn thành bài học",isPresented:$complete) { Button("Tập lại") { reset() }; Button("Đóng",role:.cancel) {} } message:{ Text("Điểm: \(finalScore)% · Độ chính xác nốt: \(accuracy)%"+(mode=="Đúng nhịp" ? " · Nhịp: \(rhythm)%" : "")) }
    }
    private func reset() { demo=false; metro=false; demoIndex=nil; index=0; mistakes=0; rhythmErrors=0; timingGood=0; timingTotal=0; lastTime=nil; held.removeAll(); fresh.removeAll(); complete=false; feedback="Bắt đầu bằng phím được tô vàng."; audio.allOff() }
    private func noteDown(_ n:Int) {
        guard !demo else { return }; audio.down(n); held.insert(n); fresh.insert(n)
        guard let step else { return }
        let required=Set(step.notes)
        guard required.contains(n) else { mistakes+=1; feedback="Sai nốt: hãy chơi \(step.label)"; return }
        guard required.isSubset(of:held), !fresh.isDisjoint(with:required), held.isSubset(of:required) else { feedback="Giữ các nốt để hoàn thành hợp âm."; return }
        let now=ProcessInfo.processInfo.systemUptime
        var good=true
        if mode=="Đúng nhịp",let last=lastTime,index>0 { let expected=lesson.steps[index-1].beats*60/bpm; let actual=now-last; good=abs(actual-expected)<=max(0.14,expected*0.25); timingTotal+=1; if good { timingGood+=1 } else { rhythmErrors+=1 } }
        lastTime=now; fresh.removeAll(); index+=1; feedback=good ? "Đúng! Tiếp tục nào." : "Đúng nốt, chưa đúng nhịp."
        if index==lesson.steps.count { finalScore=mode=="Đúng nhịp" ? Int((Double(accuracy)*0.7+Double(rhythm)*0.3).rounded()) : accuracy; onFinish(finalScore); metro=false; complete=true }
    }
}
