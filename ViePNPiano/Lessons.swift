import Foundation

struct PianoStep: Hashable {
    let notes: [Int]
    let beats: Double
    let fingers: String
    init(_ notes: [Int], _ beats: Double = 1, _ fingers: String = "") { self.notes = notes; self.beats = beats; self.fingers = fingers }
    var label: String { notes.map(noteName).joined(separator: " + ") }
}
struct Lesson: Identifiable {
    let id: String, title: String, level: String, detail: String, instruction: String
    let bpm: Int
    let steps: [PianoStep]
    var range: ClosedRange<Int> {
        let notes = steps.flatMap(\.notes)
        let lo = notes.min() ?? 60, hi = notes.max() ?? 72
        let start = (lo / 12) * 12
        return start...max(start + 12, hi)
    }
}
func noteName(_ n: Int) -> String {
    let names = ["Đô", "Đô♯", "Rê", "Rê♯", "Mi", "Fa", "Fa♯", "Sol", "Sol♯", "La", "La♯", "Si"]
    return names[(n % 12 + 12) % 12] + "\(n / 12 - 1)"
}
func single(_ notes: [Int], fingers: [Int] = [], beats: Double = 1) -> [PianoStep] {
    notes.enumerated().map { i, n in PianoStep([n], beats, fingers.isEmpty ? "" : "\(fingers[i % fingers.count])") }
}
let levels = ["Cơ bản", "Trung cấp", "Nâng cao"]
let foundationLessons: [Lesson] = [
    .init(id: "b1", title: "Năm nốt đầu tiên", level: levels[0], detail: "Đô – Rê – Mi – Fa – Sol", instruction: "Tay phải: ngón cái là 1, ngón út là 5. Giữ cổ tay thả lỏng. Chơi từng nốt theo hướng dẫn.", bpm: 60, steps: single([60,62,64,65,67,65,64,62,60], fingers: [1,2,3,4,5,4,3,2,1])),
    .init(id: "b2", title: "Nhịp đều 4/4", level: levels[0], detail: "Nốt đen và nốt trắng", instruction: "Bốn phách mỗi ô nhịp. Nốt trắng kéo dài hai phách. Nghe mẫu trước khi tập.", bpm: 65, steps: [.init([60]),.init([60]),.init([64],2),.init([62]),.init([62]),.init([60],2)]),
    .init(id: "b3", title: "Ode to Joy", level: levels[0], detail: "Giai điệu Beethoven – bản tập đơn giản", instruction: "Chơi từng nốt, giữ nhịp đều. Đây là đoạn giai điệu giản lược.", bpm: 75, steps: single([64,64,65,67,67,65,64,62,60,60,62,64]) + [.init([64],1.5),.init([62],0.5),.init([62],2)]),
    .init(id: "b4", title: "Gam Đô trưởng", level: levels[0], detail: "Một quãng tám · đổi ngón", instruction: "Tay phải đi lên: 1-2-3-1-2-3-4-5. Luồn ngón cái sau Mi. Đi xuống theo chiều ngược lại.", bpm: 70, steps: single([60,62,64,65,67,69,71,72,71,69,67,65,64,62,60], fingers: [1,2,3,1,2,3,4,5,4,3,2,1,3,2,1])),
    .init(id: "b5", title: "Tay trái làm quen", level: levels[0], detail: "Đô3 đến Sol3", instruction: "Tay trái: bắt đầu bằng ngón út trên Đô3. Đừng gồng vai khi đổi nốt.", bpm: 60, steps: single([48,50,52,53,55,53,52,50,48], fingers:[5,4,3,2,1,2,3,4,5])),
    .init(id: "m1", title: "Hợp âm trưởng và thứ", level: levels[1], detail: "C · Am · F · G", instruction: "Nhấn đồng thời ba nốt. Hợp âm C: Đô–Mi–Sol; Am: La–Đô–Mi. Dùng ngón 1-3-5 khi phù hợp.", bpm: 60, steps: [.init([60,64,67],2,"1–3–5"),.init([57,60,64],2),.init([53,57,60],2),.init([55,59,62],2),.init([60,64,67],4)]),
    .init(id: "m2", title: "Gam Sol trưởng", level: levels[1], detail: "Làm quen phím đen Fa♯", instruction: "Chú ý Fa♯ thay cho Fa tự nhiên. Dùng ngón 1-2-3-1-2-3-4-5 khi đi lên.", bpm: 76, steps: single([55,57,59,60,62,64,66,67,66,64,62,60,59,57,55], fingers:[1,2,3,1,2,3,4,5,4,3,2,1,3,2,1])),
    .init(id: "m3", title: "Đệm rải hợp âm", level: levels[1], detail: "Arpeggio C – Am – F – G", instruction: "Chơi các nốt nối tiếp thay vì nhấn đồng thời. Tập chậm trước rồi tăng BPM.", bpm: 80, steps: single([60,64,67,64,57,60,64,60,53,57,60,57,55,59,62,59], beats: 0.5)),
    .init(id: "m4", title: "Hai tay phối hợp", level: levels[1], detail: "Bass và giai điệu", instruction: "Nốt trầm bằng tay trái; nốt cao bằng tay phải. Nhấn cùng lúc ở các phách có hai nốt.", bpm: 60, steps: [.init([48,64]),.init([65]),.init([55,67]),.init([64]),.init([53,69]),.init([67]),.init([55,62]),.init([48,60],2)]),
    .init(id: "a1", title: "Gam bán cung", level: levels[2], detail: "Chromatic · 12 bán âm", instruction: "Giữ chuyển động nhỏ. Tập đều các phím trắng và đen, không chạy nhanh nếu còn sai nốt.", bpm: 96, steps: single(Array(60...72) + Array((60...71).reversed()), beats: 0.5)),
    .init(id: "a2", title: "Hợp âm đảo", level: levels[2], detail: "Voice leading C – G – Am – F", instruction: "Giữ các nốt chung khi chuyển hợp âm; chọn thế đảo để giảm quãng di chuyển.", bpm: 80, steps: [.init([60,64,67],2),.init([59,62,67],2),.init([60,64,69],2),.init([60,65,69],2),.init([60,64,67],4)]),
    .init(id: "a3", title: "Hợp âm bảy", level: levels[2], detail: "Cmaj7 · Dm7 · G7", instruction: "Luyện màu sắc jazz cơ bản. Nhấn bốn nốt đồng thời, nghe sự căng và giải quyết về Cmaj7.", bpm: 70, steps: [.init([60,64,67,71],2),.init([62,65,69,72],2),.init([59,62,65,67],2),.init([60,64,67,71],4)]),
    .init(id: "a4", title: "Đảo phách", level: levels[2], detail: "Syncopation · nửa phách", instruction: "Nghe mẫu, đếm 1-và-2-và. Chú ý các nốt kéo dài qua phách mạnh.", bpm: 95, steps: [.init([60],0.5),.init([64],1),.init([67],0.5),.init([69],1.5),.init([67],0.5),.init([64],0.5),.init([62],1),.init([60],2.5)])
]

private func makeScale(_ root: Int, intervals: [Int], octaves: Int = 1) -> [Int] {
    let up = (0..<octaves).flatMap { o in intervals.map { root + o * 12 + $0 } } + [root + octaves * 12]
    return up + Array(up.dropLast().reversed())
}
private let majorIntervals = [0,2,4,5,7,9,11]
private let minorIntervals = [0,2,3,5,7,8,11]
private let scaleRoots: [(String,Int)] = [("Đô",60),("Rê",62),("Mi",64),("Fa",53),("Sol",55),("La",57),("Si",59),("Si♭",58),("Mi♭",63),("La♭",56),("Rê♭",61),("Sol♭",54)]
private let majorScales: [Lesson] = scaleRoots.enumerated().map { i, key in
    Lesson(id:"scale-major-\(i)",title:"Gam \(key.0) trưởng",level:levels[1],detail:"Kỹ thuật · một quãng tám",instruction:"Tập từng tay riêng, nghe mẫu để nhận biết vị trí phím đen. Giữ nhịp đều; chọn cách đặt ngón phù hợp với giọng, không cố dùng cùng một mẫu ngón cho mọi gam.",bpm:72,steps:single(makeScale(key.1,intervals:majorIntervals)))
}
private let minorScales: [Lesson] = scaleRoots.enumerated().map { i, key in
    Lesson(id:"scale-minor-\(i)",title:"Gam \(key.0) thứ hòa thanh",level:levels[2],detail:"Kỹ thuật · bậc VII nâng cao",instruction:"Lắng nghe bậc VII nâng và quãng hai tăng giữa bậc VI–VII. Tập chậm từng tay, sau đó tăng tốc.",bpm:72,steps:single(makeScale(key.1,intervals:minorIntervals),beats:0.5))
}
private let studioLessons: [Lesson] = [
    .init(id:"p1",title:"Đọc nốt trên khuông Sol",level:levels[0],detail:"Đọc nhạc · Đô4 đến Sol4",instruction:"Chọn chế độ Khuông nhạc. Đô4 nằm trên dòng kẻ phụ dưới khuông Sol; Mi4 ở dòng thứ nhất. Đọc từ dưới lên.",bpm:55,steps:single([60,64,62,65,67,64,60,62,67,60])),
    .init(id:"p2",title:"Đọc nốt trên khuông Fa",level:levels[0],detail:"Đọc nhạc · tay trái",instruction:"Chọn Khuông nhạc. Sol2 là dòng thứ nhất của khóa Fa, La2 ở khe thứ nhất. Tập đọc mà không nhìn tên phím.",bpm:55,steps:single([43,45,47,48,50,53,55,53,50,48,43])),
    .init(id:"p3",title:"Nhịp móc đơn",level:levels[0],detail:"Chia đôi phách",instruction:"Đếm 1-và-2-và. Hai nốt móc đơn chiếm một phách.",bpm:60,steps:single([60,62,64,65,67,65,64,62,60,64,67,64,60,62,64,60],beats:0.5)),
    .init(id:"p4",title:"Luyện ngón độc lập",level:levels[0],detail:"Mẫu 1–3–2–4–3–5",instruction:"Giữ các ngón chưa chơi thư giãn, không ép cổ tay. Tập ở tốc độ vừa phải.",bpm:55,steps:single([60,64,62,65,64,67,65,62,64,60],fingers:[1,3,2,4,3,5,4,2,3,1])),
    .init(id:"p5",title:"Canon · vòng hợp âm",level:levels[1],detail:"Đệm theo vòng hòa âm cổ điển",instruction:"Nghe cách bass dẫn chuyển hợp âm. Đây là bài tập hòa âm, không phải bản nhạc Canon đầy đủ.",bpm:72,steps:[[50,54,57],[45,49,52],[47,50,54],[42,45,49],[43,47,50],[50,54,57],[43,47,50],[45,49,52]].map { PianoStep($0,2) }),
    .init(id:"p6",title:"Waltz 3/4",level:levels[1],detail:"Bass – hợp âm – hợp âm",instruction:"Nhấn nhẹ phách đầu, hai phách sau mềm hơn. Đếm 1–2–3.",bpm:90,steps:[.init([48]),.init([60,64,67]),.init([60,64,67]),.init([43]),.init([59,62,67]),.init([59,62,67]),.init([48]),.init([60,64,67]),.init([60,64,67])]),
    .init(id:"p7",title:"Alberti bass",level:levels[1],detail:"Thấp – cao – giữa – cao",instruction:"Giữ các nốt đệm nhẹ và đều; không gồng ngón út.",bpm:76,steps:single([48,55,52,55,48,55,52,55,43,50,47,50,43,50,47,50],beats:0.5)),
    .init(id:"p8",title:"Đối âm hai tay",level:levels[2],detail:"Chuyển động ngược chiều",instruction:"Tay trái đi xuống trong khi tay phải đi lên, sau đó đổi chiều. Tập chậm.",bpm:60,steps:[[60,48],[62,47],[64,45],[65,43],[67,41],[65,43],[64,45],[62,47],[60,48]].map { PianoStep($0) }),
    .init(id:"p9",title:"Arpeggio hai quãng tám",level:levels[2],detail:"Đô trưởng · mở rộng quãng",instruction:"Di chuyển cẳng tay mềm mại khi đổi vị trí, không kéo căng bàn tay.",bpm:80,steps:single([48,52,55,60,64,67,72,67,64,60,55,52,48],beats:0.5)),
    .init(id:"p10",title:"Jazz II–V–I",level:levels[2],detail:"Voicing 3 nốt · Dm7 G7 Cmaj7",instruction:"Chú ý chuyển động của bậc 3 và 7. Nghe lực hút từ G7 về Cmaj7.",bpm:72,steps:[.init([50,60,65],2),.init([43,59,65],2),.init([48,59,64],4),.init([50,60,65],2),.init([43,59,65],2),.init([48,59,64],4)]),
    .init(id:"p11",title:"Gam trưởng hai quãng tám",level:levels[2],detail:"Đô trưởng · tốc độ và độ đều",instruction:"Giữ âm lượng từng nốt tương đối đều. Tăng tốc chỉ khi không còn sai nốt.",bpm:90,steps:single(makeScale(48,intervals:majorIntervals,octaves:2),beats:0.5)),
    .init(id:"p12",title:"Luyện tiết tấu ba liên",level:levels[2],detail:"Ba nốt trong một phách",instruction:"Chia mỗi phách thành ba phần bằng nhau. Tập với metronome.",bpm:60,steps:single([60,64,67,62,65,69,64,67,71,65,69,72,67,64,60],beats:1.0/3.0))
]

// Song library: simplified public-domain melodies and original study pieces.
private struct SongSeed {
    let id: String; let title: String; let credit: String; let bpm: Int; let meter: Int
    let melody: [PianoStep]; let harmony: [String]
}
private let songSeeds: [SongSeed] = [
    .init(id:"twinkle", title:"Twinkle, Twinkle, Little Star", credit:"Giai điệu truyền thống", bpm:76, meter:4, melody:[.init([60],1),.init([60],1),.init([67],1),.init([67],1),.init([69],1),.init([69],1),.init([67],2),.init([65],1),.init([65],1),.init([64],1),.init([64],1),.init([62],1),.init([62],1),.init([60],2),.init([67],1),.init([67],1),.init([65],1),.init([65],1),.init([64],1),.init([64],1),.init([62],2),.init([67],1),.init([67],1),.init([65],1),.init([65],1),.init([64],1),.init([64],1),.init([62],2),.init([60],1),.init([60],1),.init([67],1),.init([67],1),.init([69],1),.init([69],1),.init([67],2),.init([65],1),.init([65],1),.init([64],1),.init([64],1),.init([62],1),.init([62],1),.init([60],2)], harmony:["C","C","F","C","F","C","G","C","C","F","C","G","C","F","C","G","C","C","F","C","F","C","G","C"]),
    .init(id:"mary", title:"Mary Had a Little Lamb", credit:"Giai điệu truyền thống", bpm:80, meter:4, melody:[.init([64],1),.init([62],1),.init([60],1),.init([62],1),.init([64],1),.init([64],1),.init([64],2),.init([62],1),.init([62],1),.init([62],2),.init([64],1),.init([67],1),.init([67],2),.init([64],1),.init([62],1),.init([60],1),.init([62],1),.init([64],1),.init([64],1),.init([64],1),.init([64],1),.init([62],1),.init([62],1),.init([64],1),.init([62],1),.init([60],4)], harmony:["C","C","G","C","C","C","G","C"]),
    .init(id:"frere", title:"Frère Jacques", credit:"Dân ca Pháp", bpm:88, meter:4, melody:[.init([60],1),.init([62],1),.init([64],1),.init([60],1),.init([60],1),.init([62],1),.init([64],1),.init([60],1),.init([64],1),.init([65],1),.init([67],2),.init([64],1),.init([65],1),.init([67],2),.init([67],0.5),.init([69],0.5),.init([67],0.5),.init([65],0.5),.init([64],1),.init([60],1),.init([67],0.5),.init([69],0.5),.init([67],0.5),.init([65],0.5),.init([64],1),.init([60],1),.init([60],1),.init([55],1),.init([60],2),.init([60],1),.init([55],1),.init([60],2)], harmony:["C","C","C","C","C","C","C","C"]),
    .init(id:"row", title:"Row, Row, Row Your Boat", credit:"Giai điệu truyền thống", bpm:72, meter:4, melody:[.init([60],1.5),.init([60],1.5),.init([60],1),.init([62],0.5),.init([64],1.5),.init([64],1),.init([62],0.5),.init([64],1),.init([65],0.5),.init([67],3),.init([72],0.5),.init([72],0.5),.init([72],0.5),.init([67],0.5),.init([67],0.5),.init([67],0.5),.init([64],0.5),.init([64],0.5),.init([64],0.5),.init([60],0.5),.init([60],0.5),.init([60],0.5),.init([67],1),.init([65],0.5),.init([64],1),.init([62],0.5),.init([60],3)], harmony:[]),
    .init(id:"london", title:"London Bridge", credit:"Dân ca Anh", bpm:84, meter:4, melody:[.init([67],1),.init([69],1),.init([67],1),.init([65],1),.init([64],1),.init([65],1),.init([67],2),.init([62],1),.init([64],1),.init([65],2),.init([64],1),.init([65],1),.init([67],2),.init([67],1),.init([69],1),.init([67],1),.init([65],1),.init([64],1),.init([65],1),.init([67],2),.init([62],2),.init([67],2),.init([64],1),.init([60],3)], harmony:["C","C","G","C","C","C","G","C"]),
    .init(id:"birthday", title:"Happy Birthday", credit:"Giai điệu truyền thống", bpm:90, meter:3, melody:[.init([55],0.5),.init([55],0.5),.init([57],1),.init([55],1),.init([60],1),.init([59],2),.init([55],0.5),.init([55],0.5),.init([57],1),.init([55],1),.init([62],1),.init([60],2),.init([55],0.5),.init([55],0.5),.init([67],1),.init([64],1),.init([60],1),.init([59],1),.init([57],2),.init([65],0.5),.init([65],0.5),.init([64],1),.init([60],1),.init([62],1),.init([60],2)], harmony:[]),
    .init(id:"jingle", title:"Jingle Bells", credit:"James Lord Pierpont · điệp khúc", bpm:108, meter:4, melody:[.init([64],1),.init([64],1),.init([64],2),.init([64],1),.init([64],1),.init([64],2),.init([64],1),.init([67],1),.init([60],1),.init([62],1),.init([64],4),.init([65],1),.init([65],1),.init([65],1),.init([65],1),.init([65],1),.init([64],1),.init([64],1),.init([64],1),.init([64],1),.init([62],1),.init([62],1),.init([64],1),.init([62],2),.init([67],2),.init([64],1),.init([64],1),.init([64],2),.init([64],1),.init([64],1),.init([64],2),.init([64],1),.init([67],1),.init([60],1),.init([62],1),.init([64],4),.init([65],1),.init([65],1),.init([65],1),.init([65],1),.init([65],1),.init([64],1),.init([64],1),.init([64],1),.init([67],1),.init([67],1),.init([65],1),.init([62],1),.init([60],4)], harmony:[]),
    .init(id:"ode", title:"Ode to Joy", credit:"Beethoven · chủ đề chính", bpm:88, meter:4, melody:[.init([64],1),.init([64],1),.init([65],1),.init([67],1),.init([67],1),.init([65],1),.init([64],1),.init([62],1),.init([60],1),.init([60],1),.init([62],1),.init([64],1),.init([64],1.5),.init([62],0.5),.init([62],2),.init([64],1),.init([64],1),.init([65],1),.init([67],1),.init([67],1),.init([65],1),.init([64],1),.init([62],1),.init([60],1),.init([60],1),.init([62],1),.init([64],1),.init([62],1.5),.init([60],0.5),.init([60],2),.init([62],1),.init([62],1),.init([64],1),.init([60],1),.init([62],1),.init([64],0.5),.init([65],0.5),.init([64],1),.init([60],1),.init([62],1),.init([64],0.5),.init([65],0.5),.init([64],1),.init([62],1),.init([60],1),.init([62],1),.init([55],2),.init([64],1),.init([64],1),.init([65],1),.init([67],1),.init([67],1),.init([65],1),.init([64],1),.init([62],1),.init([60],1),.init([60],1),.init([62],1),.init([64],1),.init([62],1.5),.init([60],0.5),.init([60],2)], harmony:["C","C","C","G","C","C","C","C","G","C","G","C","C","C","C","C"]),
    .init(id:"amazing", title:"Amazing Grace", credit:"Thánh ca truyền thống · đoạn đầu", bpm:66, meter:3, melody:[.init([55],1),.init([60],2),.init([64],0.5),.init([60],0.5),.init([64],2),.init([62],1),.init([60],2),.init([57],1),.init([55],2),.init([55],1),.init([60],2),.init([64],0.5),.init([60],0.5),.init([64],2),.init([62],1),.init([67],4)], harmony:[]),
    .init(id:"auld", title:"Auld Lang Syne", credit:"Dân ca Scotland · đoạn đầu", bpm:76, meter:4, melody:[.init([55],1),.init([60],1.5),.init([60],0.5),.init([60],1),.init([64],1),.init([62],1.5),.init([60],0.5),.init([62],1),.init([64],1),.init([60],1.5),.init([60],0.5),.init([64],1),.init([67],1),.init([69],3),.init([69],1),.init([67],1.5),.init([64],0.5),.init([64],1),.init([60],1),.init([62],1.5),.init([60],0.5),.init([62],1),.init([64],1),.init([60],1.5),.init([57],0.5),.init([57],1),.init([55],1),.init([60],3)], harmony:[]),
    .init(id:"macdonald", title:"Old MacDonald", credit:"Dân ca truyền thống · một đoạn", bpm:96, meter:4, melody:[.init([60],1),.init([60],1),.init([60],1),.init([55],1),.init([57],1),.init([57],1),.init([55],2),.init([64],1),.init([64],1),.init([62],1),.init([62],1),.init([60],4),.init([55],0.5),.init([55],0.5),.init([60],1),.init([60],1),.init([60],1),.init([55],0.5),.init([55],0.5),.init([60],1),.init([60],1),.init([60],1),.init([60],0.5),.init([60],0.5),.init([60],0.5),.init([60],0.5),.init([60],1),.init([60],0.5),.init([60],0.5),.init([60],0.5),.init([60],0.5),.init([60],1),.init([60],1),.init([60],1),.init([60],1),.init([55],1),.init([57],1),.init([57],1),.init([55],2),.init([64],1),.init([64],1),.init([62],1),.init([62],1),.init([60],4)], harmony:[]),
    .init(id:"elise", title:"Für Elise", credit:"Beethoven · mô-típ mở đầu", bpm:72, meter:3, melody:[.init([76],0.5),.init([75],0.5),.init([76],0.5),.init([75],0.5),.init([76],0.5),.init([71],0.5),.init([74],0.5),.init([72],0.5),.init([69],1.5),.init([60],0.5),.init([64],0.5),.init([69],0.5),.init([71],1.5),.init([64],0.5),.init([68],0.5),.init([71],0.5),.init([72],1.5),.init([64],0.5),.init([76],0.5),.init([75],0.5),.init([76],0.5),.init([75],0.5),.init([76],0.5),.init([71],0.5),.init([74],0.5),.init([72],0.5),.init([69],1.5),.init([60],0.5),.init([64],0.5),.init([69],0.5),.init([71],1.5),.init([64],0.5),.init([72],0.5),.init([71],0.5),.init([69],3)], harmony:[]),
    .init(id:"morning", title:"Nắng ban mai", credit:"Sáng tác luyện tập ViePN · ballad", bpm:72, meter:4, melody:[.init([60],1),.init([64],1),.init([67],1),.init([69],1),.init([67],2),.init([64],2),.init([62],1),.init([65],1),.init([69],1),.init([67],1),.init([64],2),.init([60],2),.init([65],1),.init([69],1),.init([72],1),.init([69],1),.init([67],1),.init([64],1),.init([62],1),.init([60],1),.init([62],1),.init([64],1),.init([67],1),.init([62],1),.init([60],4)], harmony:["C","C","Dm","C","F","C","G","C"]),
    .init(id:"river", title:"Dòng sông yên bình", credit:"Sáng tác luyện tập ViePN · waltz", bpm:84, meter:3, melody:[.init([64],1),.init([67],1),.init([72],1),.init([71],1),.init([67],1),.init([64],1),.init([65],1),.init([69],1),.init([72],1),.init([69],1),.init([65],1),.init([62],1),.init([64],1),.init([67],1),.init([72],1),.init([74],1),.init([71],1),.init([67],1),.init([65],1),.init([62],1),.init([59],1),.init([60],3)], harmony:["C","C","F","Dm","C","G","G","C"]),
    .init(id:"rain", title:"Mưa bên cửa sổ", credit:"Sáng tác luyện tập ViePN · minor", bpm:64, meter:4, melody:[.init([69],1),.init([72],1),.init([76],1),.init([72],1),.init([71],1),.init([69],1),.init([64],2),.init([65],1),.init([69],1),.init([72],1),.init([69],1),.init([67],1),.init([65],1),.init([64],2),.init([69],1),.init([72],1),.init([76],1),.init([77],1),.init([76],1),.init([72],1),.init([69],2),.init([71],1),.init([68],1),.init([64],1),.init([68],1),.init([69],4)], harmony:["Am","Am","F","C","Am","Am","E","Am"]),
    .init(id:"moon", title:"Ánh trăng nhỏ", credit:"Sáng tác luyện tập ViePN · arpeggio", bpm:80, meter:4, melody:[.init([60],0.5),.init([64],0.5),.init([67],0.5),.init([72],0.5),.init([67],0.5),.init([64],0.5),.init([60],0.5),.init([64],0.5),.init([57],0.5),.init([60],0.5),.init([64],0.5),.init([69],0.5),.init([64],0.5),.init([60],0.5),.init([57],0.5),.init([60],0.5),.init([65],0.5),.init([69],0.5),.init([72],0.5),.init([77],0.5),.init([72],0.5),.init([69],0.5),.init([65],0.5),.init([69],0.5),.init([67],0.5),.init([71],0.5),.init([74],0.5),.init([79],0.5),.init([74],0.5),.init([71],0.5),.init([67],0.5),.init([71],0.5),.init([72],4)], harmony:["C","Am","F","G","C"]),
    .init(id:"cafe", title:"Chiều ở quán cà phê", credit:"Sáng tác luyện tập ViePN · jazz", bpm:96, meter:4, melody:[.init([65],0.5),.init([69],0.5),.init([72],1),.init([69],1),.init([65],1),.init([67],0.5),.init([71],0.5),.init([74],1),.init([71],1),.init([65],1),.init([64],0.5),.init([67],0.5),.init([71],1),.init([67],1),.init([64],1),.init([62],1),.init([64],1),.init([67],1),.init([60],1)], harmony:["Dm","G","C","C"]),
    .init(id:"dream", title:"Giấc mơ xa", credit:"Sáng tác luyện tập ViePN · cinematic", bpm:68, meter:4, melody:[.init([69],2),.init([72],1),.init([76],1),.init([74],2),.init([71],2),.init([67],1),.init([72],1),.init([76],1),.init([79],1),.init([77],2),.init([76],2),.init([69],1),.init([72],1),.init([77],1),.init([81],1),.init([79],2),.init([76],2),.init([74],1),.init([71],1),.init([67],1),.init([62],1),.init([60],4)], harmony:["Am","G","C","F","F","C","G","C"])
]
private let songHarmony: [String:[Int]] = ["C":[48,52,55],"F":[41,45,48],"G":[43,47,50],"Am":[45,48,52],"Dm":[50,53,57],"E":[40,44,47]]
private func arrangedSong(_ seed: SongSeed, advanced: Bool) -> [PianoStep] {
    var position=0.0
    var lastBar = -1
    var result:[PianoStep]=[]
    for step in seed.melody {
        let bar=Int(floor((position+0.00001)/Double(seed.meter)))
        let chord=songHarmony[seed.harmony[bar % seed.harmony.count]] ?? [48,52,55]
        var pitches=step.notes
        if bar != lastBar { pitches += advanced ? chord : [chord[0]] }
        else if advanced && abs(position.rounded()-position)<0.00001 { pitches.append(chord[(Int(position) % seed.meter) % chord.count]) }
        result.append(PianoStep(Array(Set(pitches)).sorted(),step.beats))
        position+=step.beats; lastBar=bar
    }
    return result
}
let songLessons: [Lesson] = songSeeds.flatMap { seed -> [Lesson] in
    let level = ["elise","moon","cafe","dream"].contains(seed.id) ? levels[1] : levels[0]
    let solo=Lesson(id:"song-\(seed.id)",title:seed.title,level:level,detail:seed.credit+" · giai điệu",instruction:"Bản luyện giản lược. Nghe mẫu rồi luyện từng nốt; chuyển sang Đúng nhịp khi đã quen.",bpm:seed.bpm,steps:seed.melody)
    guard !seed.harmony.isEmpty else { return [solo] }
    let duet=Lesson(id:"song-\(seed.id)-bass",title:seed.title+" · Hai tay",level:levels[1],detail:seed.credit+" · bass và giai điệu",instruction:"Tay trái chơi bass ở đầu ô nhịp; tay phải chơi giai điệu. Bắt đầu chậm.",bpm:seed.bpm,steps:arrangedSong(seed,advanced:false))
    let concert=Lesson(id:"song-\(seed.id)-concert",title:seed.title+" · Hòa âm",level:levels[2],detail:seed.credit+" · hòa âm luyện tập",instruction:"Tập riêng phần bass và hợp âm, sau đó phối hợp với giai điệu. Đây là bản phối luyện tập, không phải nguyên tác.",bpm:seed.bpm,steps:arrangedSong(seed,advanced:true))
    return [solo,duet,concert]
}
func lessonMeter(_ lesson: Lesson) -> Int {
    if lesson.id == "p6" { return 3 }
    return songSeeds.first { lesson.id == "song-"+$0.id || lesson.id.hasPrefix("song-"+$0.id+"-") }?.meter ?? 4
}

let lessons = foundationLessons + studioLessons + majorScales + minorScales + songLessons
