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
let lessons = foundationLessons + studioLessons + majorScales + minorScales
