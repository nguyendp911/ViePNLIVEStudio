import SwiftUI
import UIKit

struct PianoKeyboard: UIViewRepresentable {
    var range: ClosedRange<Int>
    var targets: Set<Int> = []
    var showNames = true
    var onDown: (Int) -> Void
    var onUp: (Int) -> Void
    func makeUIView(context: Context) -> KeyboardSurface { let v = KeyboardSurface(); v.isMultipleTouchEnabled = true; v.isOpaque = false; return v }
    func updateUIView(_ v: KeyboardSurface, context: Context) {
        if v.noteRange != range { v.releaseAll(); v.noteRange = range }
        v.targets = targets; v.showNames = showNames; v.onDown = onDown; v.onUp = onUp; v.setNeedsDisplay()
    }
    static func dismantleUIView(_ uiView: KeyboardSurface, coordinator: ()) { uiView.releaseAll() }
}
final class KeyboardSurface: UIView {
    var noteRange = 60...72
    var targets = Set<Int>()
    var showNames = true
    var onDown: ((Int) -> Void)?
    var onUp: ((Int) -> Void)?
    private var active: [ObjectIdentifier:Int] = [:]
    private var counts: [Int:Int] = [:]
    private let blacks = Set([1,3,6,8,10])
    private var white: [(Int,CGRect)] { let ns = noteRange.filter { !blacks.contains($0 % 12) }; let w = bounds.width / CGFloat(max(1,ns.count)); return ns.enumerated().map { ($0.element, CGRect(x: CGFloat($0.offset)*w, y: 0, width: w, height: bounds.height)) } }
    private var black: [(Int,CGRect)] { white.compactMap { n,r in let next = n+1; guard noteRange.contains(next), blacks.contains(next % 12) else { return nil }; return (next,CGRect(x:r.maxX-r.width*0.32,y:0,width:r.width*0.64,height:r.height*0.62)) } }
    private func hit(_ p: CGPoint) -> Int? { black.first(where:{$0.1.contains(p)})?.0 ?? white.first(where:{$0.1.contains(p)})?.0 }
    override func draw(_ rect: CGRect) {
        let gold = UIColor(red: 0.95, green: 0.72, blue: 0.39, alpha: 1)
        let teal = UIColor(red: 0.28, green: 0.77, blue: 0.70, alpha: 1)
        for (n,r) in white {
            let path = UIBezierPath(roundedRect: r.insetBy(dx:0.8,dy:0), cornerRadius: 5)
            let color = (counts[n] ?? 0)>0 ? teal : targets.contains(n) ? gold : UIColor(red:0.98,green:0.96,blue:0.91,alpha:1)
            paint(path, rect:r, color:color, dark:false)
            UIColor(white:0.27,alpha:1).setStroke(); path.lineWidth=1; path.stroke()
            if showNames { let s = noteName(n) as NSString; let font=UIFont.systemFont(ofSize:max(8,min(14,r.width*0.32)),weight:.semibold); let attr: [NSAttributedString.Key:Any] = [.font:font,.foregroundColor:UIColor.darkGray]; let size=s.size(withAttributes:attr); s.draw(at:CGPoint(x:r.midX-size.width/2,y:r.maxY-30),withAttributes:attr) }
        }
        for (n,r) in black {
            let path=UIBezierPath(roundedRect:r,cornerRadius:4)
            let color = (counts[n] ?? 0)>0 ? teal : targets.contains(n) ? gold : UIColor(white:0.16,alpha:1)
            paint(path, rect:r, color:color, dark:true)
            UIColor.black.setStroke(); path.lineWidth=1.5; path.stroke()
            if showNames { let s=noteName(n) as NSString; let font=UIFont.systemFont(ofSize:max(7,min(10,r.width*0.34)),weight:.medium); let attr:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:targets.contains(n) ? UIColor.black : UIColor.white]; let size=s.size(withAttributes:attr); s.draw(at:CGPoint(x:r.midX-size.width/2,y:r.maxY-19),withAttributes:attr) }
        }
    }
    private func paint(_ path:UIBezierPath, rect:CGRect, color:UIColor, dark:Bool) {
        guard let ctx=UIGraphicsGetCurrentContext() else { color.setFill(); path.fill(); return }
        ctx.saveGState(); path.addClip(); color.setFill(); ctx.fill(rect)
        let colors = [UIColor.white.withAlphaComponent(dark ? 0.19 : 0.09).cgColor, UIColor.clear.cgColor, UIColor.black.withAlphaComponent(dark ? 0.65 : 0.18).cgColor] as CFArray
        if let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors,locations:[0,0.68,1]) { ctx.drawLinearGradient(g,start:CGPoint(x:rect.midX,y:rect.minY),end:CGPoint(x:rect.midX,y:rect.maxY),options:[]) }
        ctx.restoreGState()
    }
    private func update(_ touch: UITouch, ended: Bool = false) {
        let id = ObjectIdentifier(touch), old = active[id], next = ended ? nil : hit(touch.location(in:self))
        guard old != next else { return }
        if let old { let count=(counts[old] ?? 1)-1; if count<=0 { counts.removeValue(forKey:old); onUp?(old) } else { counts[old]=count } }
        active.removeValue(forKey:id)
        if let next { active[id]=next; let count=counts[next] ?? 0; counts[next]=count+1; if count==0 { onDown?(next) } }
        setNeedsDisplay()
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?) { touches.forEach { update($0) } }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?) { touches.forEach { update($0) } }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?) { touches.forEach { update($0,ended:true) } }
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?) { touches.forEach { update($0,ended:true) } }
    func releaseAll() { for n in counts.keys { onUp?(n) }; counts.removeAll(); active.removeAll(); setNeedsDisplay() }
}
