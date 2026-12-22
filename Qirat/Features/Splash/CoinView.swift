import SceneKit
import simd
import SwiftUI
import UIKit

struct CoinView: UIViewRepresentable {
    let spins: Bool
    /// تُستدعى مرة واحدة بعد رسم أول إطار.
    let onFirstFrame: @MainActor () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFirstFrame: onFirstFrame) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let coin = CoinScene()
        context.coordinator.coin = spins ? coin : nil
        view.scene = coin.scene
        view.pointOfView = coin.camera
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 120
        view.isUserInteractionEnabled = false
        view.delegate = context.coordinator
        view.rendersContinuously = true
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {}

    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        view.delegate = nil
        view.stop(nil)
        view.scene = nil
    }

    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        var coin: CoinScene?
        private var hasRendered = false
        private let onFirstFrame: @MainActor () -> Void

        init(onFirstFrame: @escaping @MainActor () -> Void) { self.onFirstFrame = onFirstFrame }

        /// يصل من خيط الرسم. الحركة تبدأ بعد تجهيز المواد حتى لا يضيع أولها.
        func renderer(_ renderer: any SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval) {
            guard !hasRendered else { return }
            hasRendered = true
            coin?.spin()
            let callback = onFirstFrame
            DispatchQueue.main.async { MainActor.assumeIsolated { callback() } }
        }
    }
}

/// عملة بحافة مسننة و24 حبة حول الوجه، بعدد قراريط الذهب الخالص.
final class CoinScene {
    let scene = SCNScene()
    let camera = SCNNode()
    private let coin = SCNNode()
    /// تستقر العملة بميل خفيف ليبقى سُمكها ظاهراً.
    private static let restingAngles = SCNVector3(0.1, -0.45, 0)

    init() {
        scene.background.contents = UIColor.clear
        scene.lightingEnvironment.contents = Self.studioLighting()
        scene.lightingEnvironment.intensity = 2.5

        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 26
        camera.position = SCNVector3(0, 0, 5.4)
        scene.rootNode.addChildNode(camera)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 700
        key.light?.color = UIColor(hex: 0xFFF1D2)
        key.eulerAngles = SCNVector3(-0.7, -0.5, 0)
        scene.rootNode.addChildNode(key)

        buildCoin()
        coin.eulerAngles = Self.restingAngles
        scene.rootNode.addChildNode(coin)
    }

    func spin() {
        coin.eulerAngles = SCNVector3(0.42, Self.restingAngles.y - .pi * 3, 0)
        coin.scale = SCNVector3(0.62, 0.62, 0.62)
        let turn = SCNAction.rotateBy(x: CGFloat(Self.restingAngles.x) - 0.42, y: .pi * 3, z: 0, duration: 1.15)
        let grow = SCNAction.scale(to: 1, duration: 0.8)
        for action in [turn, grow] {
            action.timingFunction = { 1 - pow(1 - $0, 3.4) }
            coin.runAction(action)
        }
    }

    private func buildCoin() {
        let gold = SCNMaterial()
        gold.lightingModel = .physicallyBased
        gold.diffuse.contents = UIColor(hex: 0xF2C25A)
        gold.metalness.contents = 1.0
        gold.roughness.contents = 0.17
        gold.isDoubleSided = true

        // الزمرد نفسه المستخدم في أيقونة التطبيق.
        let emerald = SCNMaterial()
        emerald.lightingModel = .physicallyBased
        emerald.diffuse.contents = UIColor(hex: 0x12A862)
        emerald.metalness.contents = 0.5
        emerald.roughness.contents = 0.1
        emerald.clearCoat.contents = 1.0
        emerald.clearCoatRoughness.contents = 0.03

        let body = CoinGeometry.make()
        body.materials = [gold]
        coin.addChildNode(SCNNode(geometry: body))

        let emblem = SCNShape(path: Self.riyalPath(height: 1.04), extrusionDepth: 0.09)
        emblem.chamferRadius = 0.02
        emblem.materials = [emerald]
        let bead = SCNSphere(radius: 0.018)
        bead.segmentCount = 16
        bead.materials = [gold]

        // لكل وجه نسخته حتى لا يظهر الرمز معكوساً من الخلف.
        for angle in [Float(0), .pi] {
            let face = SCNNode()
            face.eulerAngles.y = angle
            let emblemNode = SCNNode(geometry: emblem)
            emblemNode.position.z = 0.105
            face.addChildNode(emblemNode)
            for index in 0..<24 {
                let beadNode = SCNNode(geometry: bead)
                let theta = Float(index) / 24 * 2 * .pi
                beadNode.position = SCNVector3(0.73 * cos(theta), 0.73 * sin(theta), 0.068)
                face.addChildNode(beadNode)
            }
            coin.addChildNode(face)
        }
    }

    private static func riyalPath(height: CGFloat) -> UIBezierPath {
        let width = height * RiyalShape.aspectRatio
        let shape = RiyalShape().path(in: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        let path = UIBezierPath(cgPath: shape.cgPath)
        path.apply(CGAffineTransform(scaleX: 1, y: -1))
        path.flatness = 0.001
        return path
    }

    /// إضاءة استوديو مرسومة برمجياً: ألواح بيضاء ناعمة على خلفية دافئة داكنة، تتكرر كل ربع دورة
    /// حتى يمر على المعدن بريق متتابع أثناء الدوران.
    private static func studioLighting() -> UIImage {
        let size = CGSize(width: 1024, height: 512)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            let sky = [0x85765A, 0x64563A, 0x3A301F, 0x15110B].map { UIColor(hex: $0).cgColor }
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: sky as CFArray, locations: [0, 0.42, 0.55, 1]
            ) {
                context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            let panels: [(frame: CGRect, blur: CGFloat, brightness: CGFloat)] = [
                (CGRect(x: 20, y: 70, width: 70, height: 150), 22, 1),
                (CGRect(x: 150, y: 60, width: 16, height: 250), 8, 0.95),
                (CGRect(x: 205, y: 250, width: 34, height: 46), 14, 0.55),
            ]
            for quarter in 0..<4 {
                for panel in panels {
                    let color = UIColor(hex: 0xFFFAEE).withAlphaComponent(panel.brightness)
                    context.setShadow(offset: .zero, blur: panel.blur * 2, color: color.cgColor)
                    color.setFill()
                    context.fill(panel.frame.offsetBy(dx: CGFloat(quarter) * 256, dy: 0))
                }
            }
        }
    }
}

/// جسم العملة كمجسم واحد: وجه محدّب قليلاً، وإطار بارز، وحافة بها 90 سناً.
private enum CoinGeometry {
    static func make() -> SCNGeometry {
        let front = profile()
        let outline = front + front.reversed().map { SIMD2($0.x, -$0.y) }
        let segments = 360
        let row = outline.count

        var positions: [SIMD3<Float>] = []
        positions.reserveCapacity(segments * row)
        for segment in 0..<segments {
            let angle = Float(segment) / Float(segments) * 2 * .pi
            let tooth = min(max(0.5 + 1.2 * cos(angle * 90), 0), 1)
            for point in outline {
                let radius = point.x > 0.985 ? point.x * (1 - 0.014 * (1 - tooth)) : point.x
                positions.append(SIMD3(radius * cos(angle), radius * sin(angle), point.y))
            }
        }

        var indices: [UInt32] = []
        indices.reserveCapacity(segments * (row - 1) * 6)
        var normals = [SIMD3<Float>](repeating: .zero, count: positions.count)
        for segment in 0..<segments {
            for step in 0..<row - 1 {
                let a = segment * row + step
                let b = (segment + 1) % segments * row + step
                for triangle in [(a, a + 1, b), (b, a + 1, b + 1)] {
                    let origin = positions[triangle.0]
                    let normal = simd_cross(positions[triangle.1] - origin, positions[triangle.2] - origin)
                    for vertex in [triangle.0, triangle.1, triangle.2] {
                        normals[vertex] += normal
                        indices.append(UInt32(vertex))
                    }
                }
            }
        }

        return SCNGeometry(
            sources: [
                SCNGeometrySource(vertices: positions.map { SCNVector3($0.x, $0.y, $0.z) }),
                SCNGeometrySource(normals: normals.enumerated().map { index, sum in
                    // مركز الوجه نقطة واحدة مكررة، فلا مساحة لبعض مثلثاته.
                    let fallback = SIMD3<Float>(0, 0, positions[index].z < 0 ? -1 : 1)
                    let normal = simd_length(sum) > 1e-9 ? simd_normalize(sum) : fallback
                    return SCNVector3(normal.x, normal.y, normal.z)
                }),
            ],
            elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)]
        )
    }

    /// مقطع نصف العملة الأمامي من المركز إلى الحافة: نصف القطر ثم الارتفاع.
    private static func profile() -> [SIMD2<Float>] {
        var points: [SIMD2<Float>] = (0...12).map { step in
            let ratio = Float(step) / 12
            return SIMD2(0.8 * ratio, 0.062 + 0.03 * (1 - ratio * ratio))
        }
        func arc(center: SIMD2<Float>, radius: Float, from start: Float, to end: Float) {
            for step in 0...6 {
                let angle = (start + (end - start) * Float(step) / 6) * .pi / 180
                points.append(center + radius * SIMD2(cos(angle), sin(angle)))
            }
        }
        arc(center: SIMD2(0.835, 0.1), radius: 0.03, from: 200, to: 90)
        arc(center: SIMD2(0.965, 0.095), radius: 0.035, from: 90, to: 0)
        return points
    }
}
