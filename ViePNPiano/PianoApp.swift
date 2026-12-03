import SwiftUI
import UIKit

@main struct ViePNPianoApp: App {
    @StateObject private var audio = PianoAudio()
    @Environment(\.scenePhase) private var phase
    var body: some Scene { WindowGroup { HomeView().environmentObject(audio).preferredColorScheme(.dark).onAppear { audio.prepare() }.onChange(of: phase) { p in if p != .active { audio.stopVocal(); audio.allOff() } else { audio.prepare() } } } }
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
    @State private var songQuery = ""
    @State private var songLevel = "Tất cả"
    private var visibleSongs: [Lesson] { songLessons.filter { (songLevel == "Tất cả" || $0.level == songLevel) && (songQuery.isEmpty || "\($0.title) \($0.detail)".localizedStandardContains(songQuery)) } }
    private var scores: [String:Int] { (try? JSONDecoder().decode([String:Int].self,from:saved)) ?? [:] }
    var body: some View {
        TabView {
            NavigationStack { ScrollView { VStack(alignment:.leading,spacing:20) {
                VStack(alignment:.leading,spacing:10) { Text("VIEPN  /  MUSIC STUDIO").font(.caption.weight(.semibold)).tracking(3).foregroundStyle(gold); Text("Chạm vào\nâm nhạc.").font(.system(size:45,weight:.semibold,design:.serif)); Text("Học piano theo từng nốt, từng nhịp và từng bước tiến.").foregroundStyle(.secondary); HStack { Text("\(scores.values.filter{$0>=80}.count)/\(lessons.count) bài đạt 80+").font(.subheadline.bold()); Spacer(); Image(systemName:"music.note.list").foregroundStyle(gold) }; ProgressView(value:Double(scores.values.filter{$0>=80}.count),total:Double(lessons.count)).tint(gold) }.padding(22).background(LinearGradient(colors:[panel,ink],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:24))
                if let error=audio.error { Text("Âm thanh: \(error)").font(.caption).foregroundStyle(.orange) }
                HStack { Image(systemName:"magnifyingglass").foregroundStyle(gold); TextField("Tìm bài học, gam, hợp âm",text:$query).autocorrectionDisabled() }.padding(13).background(panel,in:RoundedRectangle(cornerRadius:14))
                ScrollView(.horizontal,showsIndicators:false) { HStack { ForEach(["Tất cả"]+levels,id:\.self) { item in Button { filter=item } label:{ Text(item).font(.subheadline.weight(.semibold)).padding(.horizontal,15).padding(.vertical,10).foregroundStyle(filter==item ? Color.black : gold).background(filter==item ? gold : panel,in:Capsule()) }.buttonStyle(.plain) } } }
                ForEach(levels.filter{filter=="Tất cả" || $0==filter},id:\.self) { level in VStack(alignment:.leading,spacing:10) { Text(level).font(.title2.bold()); ForEach(lessons.filter{!$0.id.hasPrefix("song-") && $0.level==level && (query.isEmpty || "\($0.title) \($0.detail)".localizedCaseInsensitiveContains(query))}) { lesson in NavigationLink { PracticeView(lesson:lesson) { value in var new=scores; new[lesson.id]=max(value,new[lesson.id] ?? 0); if let data=try? JSONEncoder().encode(new) { saved=data } } } label: { HStack(spacing:14) { ZStack { RoundedRectangle(cornerRadius:13).fill(gold.opacity(0.12)).frame(width:46,height:46); Image(systemName:"music.note").foregroundStyle(gold) }; VStack(alignment:.leading,spacing:5) { Text(lesson.title).font(.headline); Text(lesson.detail).font(.caption).foregroundStyle(.secondary) }; Spacer(); if let score=scores[lesson.id] { Text("\(score)%").font(.caption.bold()).foregroundStyle(mint) }; Image(systemName:"chevron.right").font(.caption).foregroundStyle(.secondary) }.padding(13).background(panel,in:RoundedRectangle(cornerRadius:16)) }.buttonStyle(.plain) } } }
            }.padding(18) }.background(ink).navigationTitle("Học piano").navigationBarTitleDisplayMode(.inline) }.tabItem { Label("Học",systemImage:"book.closed") }
            NavigationStack {
                VStack(alignment:.leading,spacing:8) {
                    HStack {
                        VStack(alignment:.leading,spacing:2) {
                            Text("REPERTOIRE  /  PREMIUM").font(.caption2.bold()).tracking(2).foregroundStyle(gold)
                            Text("Thư viện bài nhạc").font(.title2.bold())
                        }
                        Spacer()
                        Text("\(songLessons.count) bản luyện").font(.caption.bold()).foregroundStyle(gold)
                        TextField("Tìm bài nhạc",text:$songQuery).textFieldStyle(.roundedBorder).frame(maxWidth:230)
                    }
                    Picker("Cấp độ",selection:$songLevel) { ForEach(["Tất cả"]+levels,id:\.self) { Text($0).tag($0) } }.pickerStyle(.segmented)
                    ScrollView {
                        LazyVGrid(columns:[GridItem(.adaptive(minimum:240),spacing:10)],spacing:10) {
                            ForEach(visibleSongs) { song in
                                NavigationLink {
                                    PracticeView(lesson:song) { value in
                                        var new=scores; new[song.id]=max(value,new[song.id] ?? 0)
                                        if let data=try? JSONEncoder().encode(new) { saved=data }
                                    }
                                } label: {
                                    HStack(spacing:12) {
                                        Image(systemName:"music.quarternote.3").font(.title2).foregroundStyle(gold).frame(width:36,height:44)
                                        VStack(alignment:.leading,spacing:4) {
                                            Text(song.title).font(.headline).lineLimit(2)
                                            Text(song.detail).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                                            Text("\(song.level)  ·  \(song.bpm) BPM").font(.caption2).foregroundStyle(gold)
                                        }
                                        Spacer(minLength:2)
                                        if let score=scores[song.id] { Text("\(score)%").font(.caption2.bold()).foregroundStyle(mint) }
                                        Image(systemName:"play.circle").foregroundStyle(gold)
                                    }.padding(12).frame(maxWidth:.infinity,alignment:.leading).background(panel,in:RoundedRectangle(cornerRadius:14))
                                }.buttonStyle(.plain)
                            }
                        }
                        if visibleSongs.isEmpty { Text("Không tìm thấy bài nhạc phù hợp.").foregroundStyle(.secondary).padding() }
                    }
                }.padding(12).background(ink).toolbar(.hidden,for:.navigationBar)
            }.tabItem { Label("Bài nhạc",systemImage:"music.note.list") }
            NavigationStack { FreePlayView() }.tabItem { Label("Piano",systemImage:"pianokeys") }
            NavigationStack { VocalStudioView() }.tabItem { Label("Vocal",systemImage:"waveform") }
            NavigationStack { ScrollView { VStack(alignment:.leading,spacing:16) { Text("Hành trình của bạn").font(.largeTitle.bold()); Text("\(scores.count) / \(lessons.count) bài đã hoàn thành").foregroundStyle(.secondary); ForEach(lessons) { l in HStack { VStack(alignment:.leading) { Text(l.title); Text(l.level).font(.caption).foregroundStyle(.secondary) }; Spacer(); Text(scores[l.id].map{"\($0)%"} ?? "Chưa tập").foregroundStyle(scores[l.id] == nil ? Color.secondary : mint) }.padding(12).background(panel,in:RoundedRectangle(cornerRadius:12)) }; Button("Xóa tiến độ",role:.destructive) { saved=Data() } }.padding(20) }.background(ink).navigationTitle("Tiến độ") }.tabItem { Label("Tiến độ",systemImage:"chart.bar.xaxis") }
        }.tint(gold)
    }
}

struct FreePlayView: View {
    @EnvironmentObject var audio: PianoAudio
    @State private var octave=4
    @State private var twoOctaves=true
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
            VStack(spacing:6) {
                HStack(spacing:12) {
                    VStack(alignment:.leading,spacing:2) {
                        Text(PianoVoice.library.first{$0.id==audio.voice}?.title ?? "Concert Grand").font(.headline).foregroundStyle(gold)
                        Text("\(noteName((octave+1)*12)) – \(noteName((octave+1)*12+(twoOctaves ? 24 : 12)))").font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer(minLength:4)
                    Button { if octave>1 { octave-=1 } } label:{ Image(systemName:"minus.circle") }
                    Text("C\(octave)").font(.caption.monospacedDigit())
                    Button { if octave<(twoOctaves ? 5 : 6) { octave+=1 } } label:{ Image(systemName:"plus.circle") }
                    Button { twoOctaves.toggle(); if twoOctaves && octave>5 { octave=5 } } label:{ Text(twoOctaves ? "2 OCT" : "1 OCT").font(.caption.bold()) }
                    Button { showNames.toggle() } label:{ Image(systemName:"textformat.abc") }.tint(showNames ? gold : .secondary)
                    Button { audio.sustain.toggle() } label:{ Image(systemName:"waveform.path") }.tint(audio.sustain ? mint : gold).disabled(recording || playback)
                    Button { settings=true } label:{ Image(systemName:"slider.horizontal.3") }
                }.font(.body).padding(.horizontal,12).padding(.vertical,6).background(panel,in:RoundedRectangle(cornerRadius:12))
                HStack(spacing:12) {
                    Button { metro.toggle(); beat=0 } label:{ Image(systemName:metro ? "pause.circle.fill" : "metronome") }
                    Text("\(Int(bpm)) BPM").font(.caption.monospacedDigit())
                    Slider(value:$bpm,in:40...180,step:1).frame(maxWidth:100)
                    HStack(spacing:3) { ForEach(0..<meter) { i in Circle().fill(metro && i==beat ? gold : Color.gray.opacity(0.4)).frame(width:5,height:5) } }
                    Spacer(minLength:4)
                    Button { if recording { finishRecording() } else { audio.allOff(); audio.sustain=false; events=[]; exportURL=nil; recordedHeld.removeAll(); recordVoice=audio.voice; recordVelocity=UInt8(audio.velocity); startTime=ProcessInfo.processInfo.systemUptime; recording=true } } label:{ Label(recording ? "Dừng" : "Thu",systemImage:recording ? "stop.circle.fill" : "record.circle").foregroundStyle(.red) }.disabled(playback)
                    Button { if playback { playback=false; audio.allOff() } else { audio.allOff(); audio.sustain=false; audio.voice=recordVoice; playback=true } } label:{ Image(systemName:playback ? "stop.fill" : "play.fill") }.disabled(recording || events.isEmpty)
                    if let url=exportURL { ShareLink(item:url) { Image(systemName:"square.and.arrow.up") } }
                    Image(systemName:"speaker.wave.2").foregroundStyle(.secondary)
                    Slider(value:$audio.volume,in:0...1).frame(maxWidth:80)
                    Button { finishRecording(); playback=false; audio.allOff() } label:{ Image(systemName:"speaker.slash") }.accessibilityLabel("Ngắt tiếng")
                }.font(.caption.weight(.semibold)).padding(.horizontal,10).padding(.vertical,4)
                PianoKeyboard(range:((octave+1)*12)...((octave+1)*12+(twoOctaves ? 24 : 12)),showNames:showNames,onDown:{ n in capture(n,down:true); history.append(n); if history.count>30 { history.removeFirst() } },onUp:{ capture($0,down:false) }).allowsHitTesting(!playback).frame(maxWidth:.infinity,maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:8))
            }.padding(.horizontal,8).padding(.vertical,4)
        }.background(ink).toolbar(.hidden,for:.navigationBar)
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
    private var meter:Int { lessonMeter(lesson) }
    private var step:PianoStep? { index<lesson.steps.count ? lesson.steps[index] : nil }
    private var targets:Set<Int> { if demo,let i=demoIndex { return Set(lesson.steps[i].notes) }; return Set(step?.notes ?? []) }
    private var accuracy:Int { let total=lesson.steps.reduce(0){$0+$1.notes.count}; return Int((100*Double(total)/Double(max(1,total+mistakes))).rounded()) }
    private var rhythm:Int { timingTotal==0 ? 100 : Int((100*Double(timingGood)/Double(timingTotal)).rounded()) }
    var body: some View {
        GeometryReader { geo in
            VStack(spacing:4) {
                HStack(spacing:10) {
                    Text("\(index)/\(lesson.steps.count)").font(.caption.monospacedDigit()).foregroundStyle(gold)
                    ProgressView(value:Double(index),total:Double(lesson.steps.count)).tint(gold).frame(maxWidth:90)
                    Picker("Chế độ",selection:$mode) { Text("Từng nốt").tag("Từng nốt"); Text("Đúng nhịp").tag("Đúng nhịp") }.pickerStyle(.segmented).frame(maxWidth:170).onChange(of:mode) { _ in reset() }
                    Spacer(minLength:2)
                    Button { if demo { demo=false; demoIndex=nil; audio.allOff() } else { reset(); metro=false; audio.sustain=false; demo=true } } label:{ Label(demo ? "Dừng" : "Mẫu",systemImage:demo ? "stop.fill" : "play.fill") }
                    Button { metro.toggle(); beat=0 } label:{ Image(systemName:metro ? "pause.circle.fill" : "metronome") }
                    Text("\(Int(bpm)) BPM").font(.caption2.monospacedDigit())
                    Slider(value:$bpm,in:40...160,step:1).frame(width:64).disabled(demo || index>0)
                    Button { reset() } label:{ Image(systemName:"arrow.counterclockwise") }
                }.font(.caption.weight(.semibold)).padding(.horizontal,8)
                HStack(spacing:8) {
                    Text(demo ? (demoIndex.map{lesson.steps[$0].label} ?? "♪") : step?.label ?? "Hoàn thành").font(.headline).foregroundStyle(gold).lineLimit(1).minimumScaleFactor(0.5)
                    if let step,!demo { Text("\(step.beats.formatted()) ♩"+(step.fingers.isEmpty ? "" : " · Ngón \(step.fingers)")).font(.caption2).foregroundStyle(.secondary).lineLimit(1) }
                    Text(feedback).font(.caption2).foregroundStyle(mint).lineLimit(1)
                    Spacer(minLength:0)
                    Picker("Hiển thị",selection:$notation) { Text("Nốt rơi").tag("Nốt rơi"); Text("Khuông").tag("Khuông nhạc"); Text("Thẻ").tag("Thẻ nốt") }.pickerStyle(.segmented).frame(maxWidth:190)
                    Button { showKeyNames.toggle() } label:{ Image(systemName:showKeyNames ? "textformat.abc" : "eye.slash") }.accessibilityLabel("Tên phím")
                }.padding(.horizontal,8)
                if notation=="Nốt rơi" { FallingLane(lesson:lesson,index:demoIndex ?? index,demo:demo,start:demoStarted,bpm:bpm).frame(height:max(48,geo.size.height*0.31)) }
                else if notation=="Khuông nhạc" { StaffPanel(lesson:lesson,index:demoIndex ?? index).frame(height:max(48,geo.size.height*0.31)) }
                else { NoteStrip(lesson:lesson,index:demoIndex ?? index).frame(height:max(48,geo.size.height*0.31)) }
                PianoKeyboard(range:lesson.range,targets:targets,showNames:showKeyNames,onDown:noteDown,onUp:{ n in held.remove(n); fresh.remove(n); audio.up(n) }).allowsHitTesting(!demo).frame(maxWidth:.infinity,maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:8))
                HStack { Text("Lỗi nốt: \(mistakes)"); Spacer(); if mode=="Đúng nhịp" { Text("Đúng nhịp: \(timingGood)/\(timingTotal)") }; Spacer(); Text("Vàng: nốt cần chơi") }.font(.caption2).foregroundStyle(.secondary)
            }.padding(.horizontal,8).padding(.vertical,4)
        }.background(ink).navigationTitle(lesson.title).navigationBarTitleDisplayMode(.inline).toolbar(.visible,for:.navigationBar).toolbar(.hidden,for:.tabBar)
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
