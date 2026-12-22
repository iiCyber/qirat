import SceneKit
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

    init() {
        scene.background.contents = UIColor.clear
        scene.lightingEnvironment.contents = Self.studioLighting()
        scene.lightingEnvironment.intensity = 1.7

        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 26
        camera.camera?.wantsHDR = true
        camera.camera?.wantsExposureAdaptation = false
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
        scene.rootNode.addChildNode(coin)
    }

    func spin() {
        coin.eulerAngles = SCNVector3(0.32, -Float.pi * 3, 0)
        coin.scale = SCNVector3(0.62, 0.62, 0.62)
        let turn = SCNAction.rotateBy(x: -0.32, y: .pi * 3, z: 0, duration: 1.15)
        let grow = SCNAction.scale(to: 1, duration: 0.8)
        for action in [turn, grow] {
            action.timingFunction = { 1 - pow(1 - $0, 3.4) }
            coin.runAction(action)
        }
    }

    private func buildCoin() {
        let polished = Self.gold(0xE3BC68, roughness: 0.2)
        let satin = Self.gold(0xB98F42, roughness: 0.44)

        let rim = SCNShape(path: Self.rimPath(), extrusionDepth: 0.2)
        rim.chamferRadius = 0.022
        rim.materials = [polished]
        coin.addChildNode(SCNNode(geometry: rim))

        let field = SCNCylinder(radius: 0.9, height: 0.12)
        field.radialSegmentCount = 96
        field.materials = [satin]
        let fieldNode = SCNNode(geometry: field)
        fieldNode.eulerAngles.x = .pi / 2
        coin.addChildNode(fieldNode)

        let emblem = SCNShape(path: Self.riyalPath(height: 0.98), extrusionDepth: 0.07)
        emblem.chamferRadius = 0.014
        emblem.materials = [polished]
        let bead = SCNSphere(radius: 0.02)
        bead.segmentCount = 16
        bead.materials = [polished]

        // لكل وجه نسخته حتى لا يظهر الرمز معكوساً من الخلف.
        for angle in [Float(0), .pi] {
            let face = SCNNode()
            face.eulerAngles.y = angle
            let emblemNode = SCNNode(geometry: emblem)
            emblemNode.position.z = 0.085
            face.addChildNode(emblemNode)
            for index in 0..<24 {
                let beadNode = SCNNode(geometry: bead)
                let theta = Float(index) / 24 * 2 * .pi
                beadNode.position = SCNVector3(0.76 * cos(theta), 0.76 * sin(theta), 0.062)
                face.addChildNode(beadNode)
            }
            coin.addChildNode(face)
        }
    }

    private static func gold(_ hex: UInt32, roughness: CGFloat) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = UIColor(hex: hex)
        material.metalness.contents = 1.0
        material.roughness.contents = roughness
        return material
    }

    private static func rimPath() -> UIBezierPath {
        let path = UIBezierPath()
        let teeth = 120
        for index in 0..<teeth * 2 {
            let angle = CGFloat(index) / CGFloat(teeth * 2) * 2 * .pi
            let radius: CGFloat = index.isMultiple(of: 2) ? 1.0 : 0.984
            let point = CGPoint(x: radius * cos(angle), y: radius * sin(angle))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        path.append(UIBezierPath(ovalIn: CGRect(x: -0.86, y: -0.86, width: 1.72, height: 1.72)).reversing())
        path.usesEvenOddFillRule = true
        path.flatness = 0.001
        return path
    }

    private static func riyalPath(height: CGFloat) -> UIBezierPath {
        let width = height * RiyalShape.aspectRatio
        let shape = RiyalShape().path(in: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        let path = UIBezierPath(cgPath: shape.cgPath)
        path.apply(CGAffineTransform(scaleX: 1, y: -1))
        path.flatness = 0.001
        return path
    }

    /// إضاءة استوديو مرسومة برمجياً: خلفية خضراء داكنة ومصابيح ناعمة تنعكس على المعدن.
    private static func studioLighting() -> UIImage {
        let size = CGSize(width: 512, height: 256)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            let sky = [UIColor(hex: 0xD9D2BD).cgColor, UIColor(hex: 0x4B5A50).cgColor, UIColor(hex: 0x0A1712).cgColor]
            if let gradient = CGGradient(colorsSpace: space, colors: sky as CFArray, locations: [0, 0.45, 1]) {
                context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            context.setShadow(offset: .zero, blur: 14, color: UIColor.white.cgColor)
            UIColor.white.setFill()
            for light in [
                CGRect(x: 40, y: 46, width: 34, height: 96),
                CGRect(x: 176, y: 40, width: 20, height: 120),
                CGRect(x: 292, y: 30, width: 62, height: 58),
                CGRect(x: 432, y: 56, width: 26, height: 100),
            ] {
                context.fill(light)
            }
        }
    }
}
