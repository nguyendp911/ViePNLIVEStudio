import SwiftUI

struct NoteStrip: View {
    let lesson:Lesson; let index:Int
    var body:some View { let start=min(max(0,index),max(0,lesson.steps.count-1)); let end=min(lesson.steps.count,start+4); HStack(spacing:6) { ForEach(start..<end,id:\.self) { i in VStack(spacing:3) { Image(systemName:"music.note").font(.headline); Text(lesson.steps[i].label).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.55); Text("\(lesson.steps[i].beats.formatted()) ♩").font(.caption2) }.padding(6).frame(maxWidth:.infinity).background(i==index ? gold.opacity(0.22):panel,in:RoundedRectangle(cornerRadius:9)).foregroundStyle(i==index ? gold : Color.secondary) } } }
}
struct FallingLane: View {
    let lesson:Lesson; let index:Int; let demo:Bool; let start:Double; let bpm:Double
    var body:some View {
        TimelineView(.animation(paused: !demo)) { _ in
            Canvas { ctx,size in
                let blacks=Set([1,3,6,8,10]); let whites=lesson.range.filter{!blacks.contains($0%12)}
                let w=size.width/CGFloat(max(1,whites.count)); let bottom=size.height-5
                for i in 0...whites.count { var line=Path(); line.move(to:.init(x:CGFloat(i)*w,y:0)); line.addLine(to:.init(x:CGFloat(i)*w,y:bottom)); ctx.stroke(line,with:.color(.white.opacity(0.08))) }
                let elapsed=demo ? max(0,ProcessInfo.processInfo.systemUptime-start)*bpm/60 : 0
                var ahead=0.0
                for i in index..<min(index+12,lesson.steps.count) {
                    let step=lesson.steps[i]; let distance=max(0,ahead-elapsed); let scale:CGFloat=24
                    let height=max(12,CGFloat(step.beats)*scale-3); let y=bottom-CGFloat(distance)*scale-height
                    for n in step.notes {
                        let isBlack=blacks.contains(n%12); let base=isBlack ? n-1:n
                        guard let col=whites.firstIndex(of:base) else {continue}
                        let width=w*(isBlack ? 0.55:0.83); let x=(CGFloat(col)+(isBlack ? 1:0.5))*w-width/2
                        let r=CGRect(x:x,y:y,width:width,height:height)
                        if r.maxY>=0 && r.minY<=bottom { ctx.fill(Path(roundedRect:r,cornerRadius:4),with:.color(i==index ? gold : (n<60 ? mint : gold.opacity(0.58)))) }
                    }; ahead+=step.beats
                }
                var strike=Path(); strike.move(to:.init(x:0,y:bottom)); strike.addLine(to:.init(x:size.width,y:bottom)); ctx.stroke(strike,with:.color(gold),lineWidth:2)
            }.background(LinearGradient(colors:[ink,panel],startPoint:.top,endPoint:.bottom)).clipShape(RoundedRectangle(cornerRadius:10))
        }
    }
}
struct StaffPanel: View {
    let lesson:Lesson; let index:Int
    private func degree(_ n:Int)->Int { (n/12)*7 + [0,0,1,1,2,3,3,4,4,5,5,6][n%12] }
    var body:some View {
        Canvas { ctx,size in
            let factor=max(0.25,min(1,size.height/140)); let space:CGFloat=8*factor; let top:CGFloat=18*factor; let bass:CGFloat=88*factor
            for y in [top,bass] { for i in 0..<5 { var line=Path(); line.move(to:.init(x:23,y:y+CGFloat(i)*space)); line.addLine(to:.init(x:size.width-8,y:y+CGFloat(i)*space)); ctx.stroke(line,with:.color(.white.opacity(0.37))) } }
            ctx.draw(Text("𝄞").font(.system(size:29*factor)).foregroundColor(gold),at:.init(x:13,y:top+16*factor)); ctx.draw(Text("𝄢").font(.system(size:25*factor)).foregroundColor(gold),at:.init(x:13,y:bass+12*factor))
            let end=min(lesson.steps.count,index+5); let dx=max(16,(size.width-55)/CGFloat(max(1,end-index)))
            for i in index..<end { let step=lesson.steps[i]; let x=38+CGFloat(i-index)*dx; let color=i==index ? gold:Color.white.opacity(0.72)
                for (j,n) in step.notes.sorted().enumerated() {
                    let low=n<60; let base=low ? 43:64; let d=degree(n)-degree(base); let bottom=(low ? bass:top)+space*4; let y=bottom-CGFloat(d)*space/2
                    let nx=x+CGFloat(j%2)*3; let r=CGRect(x:nx-5,y:y-3.5*factor,width:10,height:7*factor)
                    if d<0 { for k in stride(from:-2,through:d,by:-2) { var p=Path(); let ly=bottom-CGFloat(k)*space/2; p.move(to:.init(x:nx-8,y:ly)); p.addLine(to:.init(x:nx+8,y:ly)); ctx.stroke(p,with:.color(color)) } }
                    if d>8 { for k in stride(from:10,through:d,by:2) { var p=Path(); let ly=bottom-CGFloat(k)*space/2; p.move(to:.init(x:nx-8,y:ly)); p.addLine(to:.init(x:nx+8,y:ly)); ctx.stroke(p,with:.color(color)) } }
                    let head=Path(ellipseIn:r); if step.beats>=2 { ctx.stroke(head,with:.color(color),lineWidth:1.8) } else { ctx.fill(head,with:.color(color)) }
                    if step.beats<4 { var stem=Path(); stem.move(to:.init(x:nx+5,y:y)); stem.addLine(to:.init(x:nx+5,y:y-20*factor)); if step.beats<=0.5 { stem.addLine(to:.init(x:nx+11,y:y-13*factor)) }; ctx.stroke(stem,with:.color(color),lineWidth:1.3) }
                    if [1,3,6,8,10].contains(n%12) { ctx.draw(Text("♯").font(.system(size:12)).foregroundColor(color),at:.init(x:nx-11,y:y)) }
                }
                ctx.draw(Text(String(format:"%.2g ♩",step.beats)).font(.system(size:9)).foregroundColor(color),at:.init(x:x,y:size.height-6))
            }
        }.background(panel,in:RoundedRectangle(cornerRadius:10)).accessibilityLabel("Bài đọc cao độ trên khuông Sol và Fa")
    }
}
