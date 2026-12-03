import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

@MainActor struct VocalStudioView: View {
    @EnvironmentObject private var audio:PianoAudio
    @Environment(\.scenePhase) private var phase
    @State private var files:[URL]=[]
    @State private var selected:URL?
    @State private var bundled:BundledVocal?
    @State private var importing=false
    @State private var library=false
    @State private var busy=false
    @State private var analyzing=false
    @State private var analysis:VocalAnalysis?
    @State private var analysisTask:Task<VocalAnalysis,Error>?
    @State private var position=0.0
    @State private var duration=0.0
    @State private var playing=false
    @State private var loop=false
    @State private var markA=0.0
    @State private var markB=0.0
    @State private var octave=4
    @State private var guide=true
    @State private var settings=false
    @State private var recording=false
    @State private var captureURL:URL?
    @State private var shareURL:URL?
    @State private var issue:String?
    private var folder:URL { FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("VocalLibrary",isDirectory:true) }
    private var range:ClosedRange<Int> { ((octave+1)*12)...((octave+3)*12) }
    private var targets:Set<Int> {
        guard guide,let analysis else { return [] }
        let n=analysis.notes.last { $0.start<=position && $0.end>position }
        return n.map { Set([$0.midi+audio.vocalSemitones]) } ?? []
    }
    var body:some View {
        VStack(spacing:5) {
            HStack(spacing:12) {
                VStack(alignment:.leading,spacing:2) {
                    Text("VOCAL STUDIO").font(.caption2.bold()).tracking(2).foregroundStyle(gold)
                    Text(bundled?.title ?? selected?.deletingPathExtension().lastPathComponent ?? "Chọn vocal có sẵn").font(.headline).lineLimit(1)
                }
                Spacer(minLength:2)
                Button { importing=true } label:{ Label("Nhập",systemImage:"plus.circle") }.disabled(busy || recording)
                Button { library=true } label:{ Label("Kho vocal",systemImage:"music.note.list") }.disabled(busy || recording)
                Button { settings=true } label:{ Image(systemName:"slider.horizontal.3") }
                Button { if recording { finishCapture() } else { startCapture() } } label:{ Image(systemName:recording ? "stop.circle.fill" : "record.circle").foregroundStyle(.red) }.disabled(selected==nil || busy)
                if let shareURL { ShareLink(item:shareURL,subject:Text("ViePN Piano Cover"),message:Text(bundled.map { "\($0.title) — \($0.artist) · \($0.license) · \($0.source) \($0.licenseURL). Thay đổi: phối piano, có thể đổi tốc độ/tông." } ?? "Piano cover")) { Image(systemName:"square.and.arrow.up") } }
            }.font(.subheadline).padding(.horizontal,8)
            HStack(spacing:10) {
                Button { togglePlay() } label:{ Image(systemName:playing ? "pause.circle.fill" : "play.circle.fill").font(.title2) }.disabled(selected==nil || busy)
                Text(clock(position)).font(.caption2.monospacedDigit())
                Slider(value:Binding(get:{position},set:{seek($0)}),in:0...max(0.01,duration)).disabled(selected==nil || recording)
                Text(clock(duration)).font(.caption2.monospacedDigit())
                Button("A") { markA=min(position,max(0,duration-0.5)); if markB<markA+0.5 { markB=duration } }.disabled(duration<0.5 || recording)
                Button("B") { markB=min(duration,max(position,markA+0.5)) }.disabled(duration<0.5 || recording)
                Button { loop.toggle() } label:{ Image(systemName:"repeat").foregroundStyle(loop ? mint:gold) }.disabled(duration<0.5 || recording)
                Button { requestAnalysis() } label:{ Image(systemName:"waveform.path.ecg") }.disabled(selected==nil || analyzing || busy || bundled?.solo == false)
            }.padding(.horizontal,8).font(.caption.bold())
            GeometryReader { geo in
                Canvas { ctx,size in
                    let peaks=analysis?.peaks ?? []
                    if !peaks.isEmpty {
                        let width=size.width/CGFloat(peaks.count)
                        for (i,p) in peaks.enumerated() {
                            let h=max(1,CGFloat(min(1,p))*size.height*0.85)
                            let x=CGFloat(i)*width
                            ctx.fill(Path(CGRect(x:x,y:(size.height-h)/2,width:max(1,width*0.7),height:h)),with:.color(x<=size.width*CGFloat(position/max(0.01,duration)) ? mint:gold.opacity(0.38)))
                        }
                    }
                    if loop && duration>0 {
                        ctx.fill(Path(CGRect(x:size.width*CGFloat(markA/duration),y:0,width:size.width*CGFloat((markB-markA)/duration),height:size.height)),with:.color(mint.opacity(0.13)))
                    }
                    let x=size.width*CGFloat(position/max(0.01,duration))
                    var path=Path(); path.move(to:.init(x:x,y:0)); path.addLine(to:.init(x:x,y:size.height)); ctx.stroke(path,with:.color(gold),lineWidth:2)
                }.overlay(alignment:.center) {
                    if busy || analyzing { ProgressView(busy ? "Đang nhập..." : "Đang phân tích cao độ...").font(.caption2) }
                    else if analysis==nil { Text(selected==nil ? "Mở Kho vocal để chơi ngay" : bundled?.solo == false ? "Hợp xướng: chơi đệm tự do" : "Chạm biểu tượng sóng để phân tích giọng hát").font(.caption2).foregroundStyle(.secondary) }
                }
            }.frame(height:44).background(panel,in:RoundedRectangle(cornerRadius:8))
            HStack(spacing:12) {
                Button { if octave>1 { octave-=1 } } label:{ Image(systemName:"minus.circle") }
                Text("C\(octave)–C\(octave+2)").font(.caption2.monospaced())
                Button { if octave<5 { octave+=1 } } label:{ Image(systemName:"plus.circle") }
                Button { guide.toggle() } label:{ Image(systemName:guide ? "lightbulb.fill":"lightbulb") }.foregroundStyle(guide ? mint:gold)
                Text(targets.sorted().map(noteName).joined(separator:" · ")).font(.caption.bold()).foregroundStyle(mint).lineLimit(1)
                Spacer()
                Text("Vocal").font(.caption2); Slider(value:$audio.vocalVolume,in:0...1).frame(maxWidth:90)
                Text("Piano").font(.caption2); Slider(value:$audio.volume,in:0...1).frame(maxWidth:90)
                Text("\(Int(audio.vocalRate*100))%  ·  \(audio.vocalSemitones > 0 ? "+" : "")\(audio.vocalSemitones) st").font(.caption2.monospacedDigit()).foregroundStyle(gold)
            }.padding(.horizontal,8)
            PianoKeyboard(range:range,targets:targets,showNames:true,onDown:{audio.down($0)},onUp:{audio.up($0)}).frame(maxWidth:.infinity,maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:8))
        }.padding(8).background(ink).toolbar(.hidden,for:.navigationBar)
        .fileImporter(isPresented:$importing,allowedContentTypes:[.audio,.movie],allowsMultipleSelection:false) { result in
            switch result { case .success(let urls): if let url=urls.first { Task { await importTrack(url) } }; case .failure(let error):issue=error.localizedDescription }
        }
        .sheet(isPresented:$library) {
            NavigationStack {
                List {
                    Section("Vocal có sẵn · Offline") {
                        ForEach(BundledVocal.all) { track in
                            HStack(spacing:12) {
                                Button {
                                    if let url=track.file { library=false; load(url,track:track) }
                                    else { issue="Thiếu tài nguyên vocal trong bản build." }
                                } label: {
                                    HStack {
                                        Image(systemName:track.solo ? "mic.fill":"person.3.fill").foregroundStyle(gold)
                                        VStack(alignment:.leading,spacing:4) {
                                            Text(track.title).font(.headline)
                                            Text(track.artist+" · "+track.license).font(.caption2).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName:"play.circle.fill").foregroundStyle(gold)
                                    }
                                }.buttonStyle(.plain).disabled(track.file==nil)
                                if let url=URL(string:track.source) { Link(destination:url) { Image(systemName:"info.circle") } }
                            }
                        }
                    }
                    Section("Vocal đã nhập") {
                        if files.isEmpty { Text("Chưa có tệp riêng.").foregroundStyle(.secondary) }
                        ForEach(files,id:\.self) { url in
                            Button { library=false; load(url) } label:{ Text(url.lastPathComponent).lineLimit(1) }
                        }
                    }
                }.navigationTitle("Kho Vocal Premium").toolbar { ToolbarItem(placement:.confirmationAction) { Button("Xong") { library=false } } }
            }
        }
        .sheet(isPresented:$settings) {
            NavigationStack { Form {
                Section("Tempo và tông") {
                    Text("Tốc độ \(Int(audio.vocalRate*100))%")
                    Slider(value:$audio.vocalRate,in:0.5...1.5,step:0.05).disabled(recording)
                    Stepper("Cao độ \(audio.vocalSemitones) bán âm",value:$audio.vocalSemitones,in:-12...12).disabled(recording)
                    Button("Khôi phục tempo & tông") { audio.vocalRate=1; audio.vocalSemitones=0 }.disabled(recording)
                }
                Section("Hướng dẫn") {
                    Text("Phân tích cao độ phù hợp với vocal đơn âm đã tách; bài hát có nhạc nền hoặc nhiều giọng có thể cho kết quả sai. Phiên bản này chưa tự tách vocal.")
                    Text("Thu cover xuất WAV gồm cả tệp đang phát và piano bạn chơi. Chỉ nhập nhạc bạn có quyền sử dụng.")
                    Text("A–B: đặt hai mốc rồi bật lặp để luyện đoạn khó.")
                    if let track=bundled { Text(track.artist+" · "+track.license); if let url=URL(string:track.source) { Link("Nguồn bản thu",destination:url) }; if let url=URL(string:track.licenseURL), !track.licenseURL.isEmpty { Link("Giấy phép",destination:url) }; if track.license.hasPrefix("CC BY-SA") { Text("Nếu chia sẻ cover, ghi công, dẫn nguồn, nêu thay đổi và áp dụng giấy phép tương thích CC BY-SA.") } }
                }
            }.navigationTitle("Vocal Settings").toolbar { ToolbarItem(placement:.confirmationAction) { Button("Xong") { settings=false } } } }
        }
        .alert("Vocal Studio",isPresented:Binding(get:{issue != nil},set:{if !$0 {issue=nil}})) { Button("Đóng") {issue=nil} } message:{Text(issue ?? "")}
        .onAppear { refresh(); if selected==nil, let first=BundledVocal.all.first, let url=first.file { load(url,track:first) } }
        .onDisappear { cleanup() }
        .onChange(of:phase) { if $0 != .active { cleanup() } }
        .task(id:playing) {
            while playing && !Task.isCancelled {
                if let current=audio.vocalPosition() {
                    position=min(duration,max(0,current))
                    if loop && position>=markB { seek(markA) }
                    else if position>=duration-0.045 { audio.stopVocal(); playing=false; position=duration; finishCapture() }
                }
                try? await Task.sleep(nanoseconds:35_000_000)
            }
        }
    }
    private func clock(_ value:Double)->String { let n=max(0,Int(value)); return String(format:"%d:%02d",n/60,n%60) }
    private func refresh() {
        try? FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        files=((try? FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil,options:.skipsHiddenFiles)) ?? []).sorted{$0.lastPathComponent<$1.lastPathComponent}
    }
    private func importTrack(_ url:URL) async {
        guard !busy else { return }; busy=true; defer {busy=false}
        cleanup()
        let access=url.startAccessingSecurityScopedResource(); defer {if access {url.stopAccessingSecurityScopedResource()}}
        refresh()
        let title=url.deletingPathExtension().lastPathComponent
        var dest=folder.appendingPathComponent(url.lastPathComponent)
        if FileManager.default.fileExists(atPath:dest.path) { dest=folder.appendingPathComponent("\(title)-\(UUID().uuidString.prefix(6)).\(url.pathExtension)") }
        do {
            if (try? AVAudioFile(forReading:url)) != nil {
                try FileManager.default.copyItem(at:url,to:dest)
            } else {
                dest=folder.appendingPathComponent("\(title)-\(UUID().uuidString.prefix(6)).m4a")
                let asset=AVURLAsset(url:url)
                guard let exporter=AVAssetExportSession(asset:asset,presetName:AVAssetExportPresetAppleM4A) else { throw NSError(domain:"Vocal",code:6,userInfo:[NSLocalizedDescriptionKey:"Không trích xuất được âm thanh"]) }
                exporter.outputURL=dest; exporter.outputFileType = .m4a
                await withCheckedContinuation { (continuation:CheckedContinuation<Void,Never>) in exporter.exportAsynchronously {continuation.resume()} }
                guard exporter.status == .completed else { throw exporter.error ?? NSError(domain:"Vocal",code:7,userInfo:[NSLocalizedDescriptionKey:"Không chuyển đổi được tệp"]) }
            }
            refresh(); load(dest)
        } catch { try? FileManager.default.removeItem(at:dest); issue=error.localizedDescription }
    }
    private func load(_ url:URL,track:BundledVocal?=nil) {
        cleanup(); analysis=nil; selected=nil; bundled=track; shareURL=nil; position=0; duration=0
        do { duration=try audio.loadVocal(url); selected=url; markA=0; markB=duration; loop=false; if track?.solo != false { requestAnalysis() } }
        catch {issue=error.localizedDescription}
    }
    private func requestAnalysis() {
        guard let url=selected,!analyzing,bundled?.solo != false else {return}
        analyzing=true
        let task=Task.detached(priority:.utility) {try VocalAnalyzer.analyze(url)}
        analysisTask=task
        Task {
            do { let result=try await task.value; if selected==url && !task.isCancelled {analysis=result} }
            catch { if !task.isCancelled && selected==url {issue=error.localizedDescription} }
            if selected==url && !task.isCancelled { analyzing=false; analysisTask=nil }
        }
    }
    private func seek(_ value:Double) {
        position=max(0,min(duration,value))
        if playing { audio.playVocal(at:min(position,max(0,duration-0.02))) }
    }
    private func togglePlay() {
        if playing { position=min(duration,audio.vocalPosition() ?? position); audio.stopVocal(); playing=false; finishCapture() }
        else { if position>=duration-0.05 {position=loop ? markA:0}; audio.playVocal(at:position); playing=true }
    }
    private func startCapture() {
        do { shareURL=nil; captureURL=try audio.startMixCapture(); recording=true; if !playing {togglePlay()} }
        catch {issue=error.localizedDescription}
    }
    private func finishCapture() {
        guard recording else {return}; recording=false
        if let error=audio.stopMixCapture() {issue=error; shareURL=nil} else {shareURL=captureURL}
        captureURL=nil
    }
    private func cleanup() {
        if playing {position=min(duration,audio.vocalPosition() ?? position)}
        audio.stopVocal(); playing=false; finishCapture(); audio.allOff()
        analysisTask?.cancel(); analysisTask=nil; analyzing=false
    }
}
