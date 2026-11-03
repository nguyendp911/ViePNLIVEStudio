import Foundation
import SwiftUI
import SceneKit
import AVFoundation

enum RubikSpeech {
    static let synthesizer = AVSpeechSynthesizer()

    static func say(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let speech = AVSpeechUtterance(string: text)
        speech.voice = AVSpeechSynthesisVoice(language: "vi-VN")
        speech.rate = 0.47
        synthesizer.speak(speech)
    }
}

// RUBIK được lấy trực tiếp từ mô hình RubikOriginal.glb do người dùng cung cấp.
// Trình đọc GLB gốc giúp giữ lại đầy đủ lưới 3D, vật liệu và phân cấp nút.
struct RubikRobot: View {
    let level: RubikLevel
    var height: CGFloat = 185
    @State private var scene: SCNScene = RubikSceneLoader.scene()

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            SceneView(scene: scene, pointOfView: nil, options: [])
                .background(Color.clear)
                .allowsHitTesting(false)
            Image(systemName: level == .easy ? "face.smiling.inverse" :
                   level == .medium ? "brain.head.profile" : "exclamationmark.heart.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(level == .hard ? Palette.blush :
                                 level == .medium ? Palette.gold : Palette.mint)
                .padding(8)
                .background(Palette.background.opacity(0.86), in: Circle())
                .padding(.bottom, 7)
                .padding(.trailing, 4)
        }
        .frame(height: height)
        .accessibilityLabel("RUBIK 3D: trạng thái \(level.title)")
    }
}

private enum RubikSceneLoader {
    static let cachedScene: SCNScene = loadScene()

    static func scene() -> SCNScene { cachedScene }

    static func loadScene() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor.clear
        let container = SCNNode()

        if let url = Bundle.main.url(forResource: "RubikOriginal", withExtension: "glb"),
           let data = try? Data(contentsOf: url),
           let root = try? GLBImporter.importNode(from: data) {
            container.addChildNode(root)
        } else {
            // Fallback chỉ dùng nếu asset chưa được đưa vào bundle.
            let label = SCNText(string: "RUBIK", extrusionDepth: 0.035)
            label.font = UIFont.systemFont(ofSize: 0.42, weight: .black)
            label.firstMaterial?.diffuse.contents = UIColor.systemMint
            let node = SCNNode(geometry: label)
            let bounds = node.boundingBox
            node.position = SCNVector3(-(bounds.max.x - bounds.min.x) / 2, 0, 0)
            container.addChildNode(node)
        }
        scene.rootNode.addChildNode(container)

        let hover = SCNAction.sequence([
            .moveBy(x: 0, y: 0.045, z: 0, duration: 1.4),
            .moveBy(x: 0, y: -0.045, z: 0, duration: 1.4)
        ])
        container.runAction(.repeatForever(hover))

        let light = SCNNode()
        light.light = SCNLight()
        light.light?.type = .omni
        light.light?.intensity = 1300
        light.position = SCNVector3(-2, 3, 4)
        scene.rootNode.addChildNode(light)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 680
        scene.rootNode.addChildNode(fill)

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 43
        camera.position = SCNVector3(0, 0.06, 3.25)
        camera.look(at: SCNVector3(0, 0.04, 0))
        scene.rootNode.addChildNode(camera)
        return scene
    }
}

private enum GLBImportError: Error {
    case invalidHeader, missingJSON, missingBuffer, unsupportedAccessor, invalidRange
}

private enum GLBImporter {
    static func importNode(from data: Data) throws -> SCNNode {
        guard data.count > 20, u32(data, 0) == 0x46546C67, u32(data, 4) == 2 else {
            throw GLBImportError.invalidHeader
        }
        var cursor = 12
        var jsonData: Data?
        var binaryData: Data?

        while cursor + 8 <= data.count {
            let byteCount = Int(u32(data, cursor))
            let chunkType = u32(data, cursor + 4)
            cursor += 8
            guard byteCount >= 0, cursor + byteCount <= data.count else {
                throw GLBImportError.invalidRange
            }
            let payload = data.subdata(in: cursor..<(cursor + byteCount))
            if chunkType == 0x4E4F534A { jsonData = payload }
            if chunkType == 0x004E4942 { binaryData = payload }
            cursor += byteCount
        }
        guard let jsonData,
              let binaryData,
              let gltf = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            throw GLBImportError.missingJSON
        }
        let bufferViews = gltf["bufferViews"] as? [[String: Any]] ?? []
        let accessors = gltf["accessors"] as? [[String: Any]] ?? []
        let materials = gltf["materials"] as? [[String: Any]] ?? []
        let meshes = gltf["meshes"] as? [[String: Any]] ?? []
        let nodes = gltf["nodes"] as? [[String: Any]] ?? []
        let scenes = gltf["scenes"] as? [[String: Any]] ?? []
        let selectedScene = gltf["scene"] as? Int ?? 0

        func extract(_ accessorIndex: Int) throws -> (Data, Int, Int, Int, Int) {
            guard accessors.indices.contains(accessorIndex) else {
                throw GLBImportError.unsupportedAccessor
            }
            let accessor = accessors[accessorIndex]
            guard let viewIndex = accessor["bufferView"] as? Int,
                  bufferViews.indices.contains(viewIndex) else {
                throw GLBImportError.unsupportedAccessor
            }
            let view = bufferViews[viewIndex]
            let offset = (view["byteOffset"] as? Int ?? 0) + (accessor["byteOffset"] as? Int ?? 0)
            let count = accessor["count"] as? Int ?? 0
            let componentType = accessor["componentType"] as? Int ?? 0
            let components = (accessor["type"] as? String) == "VEC3" ? 3 : 1
            let bytesPerComponent = componentType == 5126 || componentType == 5125 ? 4 :
                                    componentType == 5123 ? 2 : 1
            let stride = view["byteStride"] as? Int ?? components * bytesPerComponent
            let total = count > 0 ? ((count - 1) * stride + components * bytesPerComponent) : 0
            guard count >= 0, offset >= 0, offset + total <= binaryData.count else {
                throw GLBImportError.invalidRange
            }
            return (binaryData.subdata(in: offset..<(offset + total)),
                    count, componentType, components, stride)
        }

        func createMaterial(_ materialIndex: Int?) -> SCNMaterial {
            let result = SCNMaterial()
            guard let materialIndex, materials.indices.contains(materialIndex) else {
                result.diffuse.contents = UIColor.systemTeal
                return result
            }
            let material = materials[materialIndex]
            let pbr = material["pbrMetallicRoughness"] as? [String: Any] ?? [:]
            let rgba = pbr["baseColorFactor"] as? [Double] ?? [1, 1, 1, 1]
            if rgba.count == 4 {
                result.diffuse.contents = UIColor(red: rgba[0], green: rgba[1],
                                                  blue: rgba[2], alpha: rgba[3])
                result.transparency = CGFloat(rgba[3])
            }
            result.lightingModel = .physicallyBased
            result.metalness.contents = pbr["metallicFactor"] as? Double ?? 0
            result.roughness.contents = pbr["roughnessFactor"] as? Double ?? 0.5
            result.isDoubleSided = material["doubleSided"] as? Bool ?? false
            if let emission = material["emissiveFactor"] as? [Double], emission.count == 3 {
                result.emission.contents = UIColor(red: emission[0],
                                                   green: emission[1],
                                                   blue: emission[2], alpha: 1)
            }
            return result
        }

        func createGeometry(_ meshIndex: Int) throws -> SCNNode {
            let parent = SCNNode()
            guard meshes.indices.contains(meshIndex) else { return parent }
            let primitiveList = meshes[meshIndex]["primitives"] as? [[String: Any]] ?? []
            for primitive in primitiveList {
                guard let attributes = primitive["attributes"] as? [String: Int],
                      let positionAccessor = attributes["POSITION"],
                      let indexAccessor = primitive["indices"] as? Int else { continue }
                let (positions, count, component, components, stride) = try extract(positionAccessor)
                guard component == 5126, components == 3 else {
                    throw GLBImportError.unsupportedAccessor
                }
                var sources = [
                    SCNGeometrySource(data: positions, semantic: .vertex,
                                      vectorCount: count, usesFloatComponents: true,
                                      componentsPerVector: 3, bytesPerComponent: 4,
                                      dataOffset: 0, dataStride: stride)
                ]
                if let normalAccessor = attributes["NORMAL"] {
                    let (normals, nCount, nComponent, nComponents, nStride) = try extract(normalAccessor)
                    if nComponent == 5126 && nComponents == 3 {
                        sources.append(SCNGeometrySource(data: normals, semantic: .normal,
                                                         vectorCount: nCount, usesFloatComponents: true,
                                                         componentsPerVector: 3, bytesPerComponent: 4,
                                                         dataOffset: 0, dataStride: nStride))
                    }
                }
                let (indices, indexCount, indexType, _, _) = try extract(indexAccessor)
                let bytesPerIndex = indexType == 5125 ? 4 : indexType == 5123 ? 2 : 1
                let mode = primitive["mode"] as? Int ?? 4
                guard mode == 4 else { continue } // TRIANGLES
                let element = SCNGeometryElement(data: indices, primitiveType: .triangles,
                                                  primitiveCount: indexCount / 3,
                                                  bytesPerIndex: bytesPerIndex)
                let geometry = SCNGeometry(sources: sources, elements: [element])
                geometry.materials = [createMaterial(primitive["material"] as? Int)]
                parent.addChildNode(SCNNode(geometry: geometry))
            }
            return parent
        }

        func createNode(_ index: Int, _ depth: Int = 0) throws -> SCNNode {
            guard nodes.indices.contains(index), depth < 100 else {
                throw GLBImportError.invalidRange
            }
            let object = nodes[index]
            let node: SCNNode
            if let meshIndex = object["mesh"] as? Int {
                node = try createGeometry(meshIndex)
            } else {
                node = SCNNode()
            }
            node.name = object["name"] as? String
            if let t = object["translation"] as? [Double], t.count == 3 {
                node.position = SCNVector3(Float(t[0]), Float(t[1]), Float(t[2]))
            }
            if let s = object["scale"] as? [Double], s.count == 3 {
                node.scale = SCNVector3(Float(s[0]), Float(s[1]), Float(s[2]))
            }
            if let r = object["rotation"] as? [Double], r.count == 4 {
                node.orientation = SCNQuaternion(Float(r[0]), Float(r[1]),
                                                 Float(r[2]), Float(r[3]))
            }
            for childIndex in object["children"] as? [Int] ?? [] {
                node.addChildNode(try createNode(childIndex, depth + 1))
            }
            return node
        }

        let root = SCNNode()
        let sceneDef = scenes.indices.contains(selectedScene) ? scenes[selectedScene] : [:]
        for index in sceneDef["nodes"] as? [Int] ?? [] {
            root.addChildNode(try createNode(index))
        }
        return root
    }

    static func u32(_ data: Data, _ offset: Int) -> UInt32 {
        guard offset >= 0 && offset + 4 <= data.count else { return 0 }
        return UInt32(data[offset]) |
              (UInt32(data[offset+1]) << 8) |
              (UInt32(data[offset+2]) << 16) |
              (UInt32(data[offset+3]) << 24)
    }
}

struct RubikCard: View {
    let verdict: RubikVerdict

    var body: some View {
        WallSurface(padding: 0) {
            HStack(spacing: 3) {
                RubikRobot(level: verdict.level, height: 150)
                    .frame(width: 123)
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                        Text("RUBIK · \(verdict.level.title)")
                    }
                    .font(.caption.bold())
                    .foregroundStyle(verdict.level == .hard ? Palette.blush :
                                      verdict.level == .medium ? Palette.gold : Palette.mint)
                    Text(verdict.message)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verdict.reason)
                        .font(.caption2)
                        .foregroundStyle(Palette.muted)
                    Button {
                        RubikSpeech.say(verdict.message)
                    } label: {
                        Label("Nghe nhận xét", systemImage: "speaker.wave.2")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.mint)
                    }
                }
                .padding(.vertical, 17)
                .padding(.trailing, 13)
                Spacer(minLength: 0)
            }
        }
    }
}
