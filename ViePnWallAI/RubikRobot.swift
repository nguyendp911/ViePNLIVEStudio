import SwiftUI
import SceneKit
import AVFoundation

enum RubikSpeech {
    static let synthesizer = AVSpeechSynthesizer()
    static func say(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "vi-VN")
        utterance.rate = 0.48
        synthesizer.speak(utterance)
    }
}

struct RubikRobot: View {
    let level: RubikLevel
    var height: CGFloat = 175
    @State private var scene: SCNScene

    init(level: RubikLevel, height: CGFloat = 175) {
        self.level = level
        self.height = height
        _scene = State(initialValue: RubikScene.make(level: level))
    }

    var body: some View {
        SceneView(scene: scene, options: [])
            .frame(height: height)
            .allowsHitTesting(false)
            .accessibilityLabel("RUBIK đang thể hiện mức \(level.title)")
            .onChange(of: level) { _, current in
                scene = RubikScene.make(level: current)
            }
    }
}

private enum RubikScene {
    static func make(level: RubikLevel) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor.clear
        let robot = SCNNode()
        scene.rootNode.addChildNode(robot)

        let blue = UIColor(red: 0.23, green: 0.59, blue: 0.91, alpha: 1)
        let dark = UIColor(red: 0.06, green: 0.12, blue: 0.23, alpha: 1)
        let bright: UIColor = {
            switch level {
            case .easy: return UIColor(red: 0.25, green: 0.94, blue: 0.73, alpha: 1)
            case .medium: return UIColor.orange
            case .hard: return UIColor(red: 1.0, green: 0.35, blue: 0.49, alpha: 1)
            }
        }()

        func box(_ width: CGFloat, _ height: CGFloat, _ depth: CGFloat,
                 radius: CGFloat, color: UIColor, x: Float, y: Float, z: Float) {
            let geometry = SCNBox(width: width, height: height, length: depth,
                                  chamferRadius: radius)
            geometry.firstMaterial?.diffuse.contents = color
            geometry.firstMaterial?.metalness.contents = 0.35
            geometry.firstMaterial?.roughness.contents = 0.25
            let node = SCNNode(geometry: geometry)
            node.position = SCNVector3(x, y, z)
            robot.addChildNode(node)
        }

        func sphere(_ radius: CGFloat, color: UIColor, x: Float, y: Float, z: Float) {
            let geometry = SCNSphere(radius: radius)
            geometry.firstMaterial?.diffuse.contents = color
            geometry.firstMaterial?.emission.contents = color.withAlphaComponent(0.38)
            let node = SCNNode(geometry: geometry)
            node.position = SCNVector3(x, y, z)
            robot.addChildNode(node)
        }

        // Đầu robot có độ nổi và viền bo; khuôn mặt ở phía hướng camera.
        box(1.95, 1.48, 1.12, radius: 0.27, color: blue, x: 0, y: 0.75, z: 0)
        box(1.63, 1.12, 0.09, radius: 0.19, color: dark, x: 0, y: 0.78, z: 0.58)
        sphere(0.135, color: bright, x: -0.42, y: 0.98, z: 0.66)
        sphere(0.135, color: bright, x: 0.42, y: 0.98, z: 0.66)

        // Miệng đổi theo ba trạng thái Dễ, Vừa, Khó.
        for index in -7...7 {
            let x = Float(index) * 0.052
            let y: Float
            switch level {
            case .easy: y = 0.49 + 0.19 * (x * x / 0.14)
            case .medium: y = 0.57
            case .hard: y = 0.67 - 0.17 * (x * x / 0.14)
            }
            sphere(0.031, color: bright, x: x, y: y, z: 0.66)
        }

        // Ăng-ten, thân và bốn viên gạch màu kiểu Rubik.
        box(0.10, 0.30, 0.10, radius: 0.04, color: blue, x: 0, y: 1.62, z: 0)
        sphere(0.12, color: bright, x: 0, y: 1.80, z: 0)
        box(1.05, 0.94, 0.85, radius: 0.20, color: blue, x: 0, y: -0.58, z: 0)
        box(0.60, 0.56, 0.07, radius: 0.07, color: dark, x: 0, y: -0.54, z: 0.46)
        let tiles: [(Float, Float, UIColor)] = [
            (-0.15, -0.40, .systemYellow), (0.15, -0.40, .systemGreen),
            (-0.15, -0.69, .systemPink), (0.15, -0.69, .systemCyan)
        ]
        for (x, y, color) in tiles {
            box(0.23, 0.23, 0.055, radius: 0.025, color: color, x: x, y: y, z: 0.52)
        }
        box(0.25, 0.70, 0.28, radius: 0.10, color: blue, x: -0.73, y: -0.55, z: 0)
        box(0.25, 0.70, 0.28, radius: 0.10, color: blue, x: 0.73, y: -0.55, z: 0)
        box(0.30, 0.45, 0.34, radius: 0.10, color: blue, x: -0.29, y: -1.30, z: 0)
        box(0.30, 0.45, 0.34, radius: 0.10, color: blue, x: 0.29, y: -1.30, z: 0)

        let animation = SCNAction.sequence([
            .moveBy(x: 0, y: 0.09, z: 0, duration: 1.35),
            .moveBy(x: 0, y: -0.09, z: 0, duration: 1.35)
        ])
        robot.runAction(.repeatForever(animation))

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 750
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let light = SCNLight()
        light.type = .omni
        light.intensity = 1000
        let lightNode = SCNNode()
        lightNode.light = light
        lightNode.position = SCNVector3(-3, 4, 5)
        scene.rootNode.addChildNode(lightNode)

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 43
        camera.position = SCNVector3(0, 0.05, 6.1)
        scene.rootNode.addChildNode(camera)
        return scene
    }
}

struct RubikCard: View {
    let verdict: RubikVerdict

    var body: some View {
        HStack(spacing: 10) {
            RubikRobot(level: verdict.level, height: 144)
                .frame(width: 110)
            VStack(alignment: .leading, spacing: 8) {
                Text("RUBIK · \(verdict.level.title)")
                    .font(.caption.bold())
                    .foregroundStyle(Palette.mint)
                Text(verdict.message).font(.subheadline)
                Text(verdict.reason)
                    .font(.caption2)
                    .foregroundStyle(Palette.muted)
                Button {
                    RubikSpeech.say(verdict.message)
                } label: {
                    Label("Nghe RUBIK", systemImage: "speaker.wave.2")
                        .font(.caption)
                }
            }
        }
        .wallCard()
    }
}
