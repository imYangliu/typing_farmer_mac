import SpriteKit
import SwiftUI

struct FarmSpriteLayer: NSViewRepresentable {
    var matureCount: Int
    var recentHitCount: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> SKView {
        let view = SKView(frame: .zero)
        view.allowsTransparency = true
        view.ignoresSiblingOrder = true
        view.presentScene(context.coordinator.scene)
        return view
    }

    func updateNSView(_ view: SKView, context: Context) {
        let scene = context.coordinator.scene
        if scene.size != view.bounds.size {
            scene.size = view.bounds.size
            scene.layoutField()
        }
        scene.updateActivity(matureCount: matureCount, recentHitCount: recentHitCount)
    }

    final class Coordinator {
        fileprivate let scene = FarmSpriteScene(size: .zero)
    }
}

fileprivate final class FarmSpriteScene: SKScene {
    private let fieldNode = SKNode()
    private let particleNode = SKNode()
    private var lastMatureCount = 0
    private var lastRecentHitCount = 0

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(fieldNode)
        addChild(particleNode)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layoutField()
    }

    func layoutField() {
        fieldNode.removeAllChildren()
        guard size.width > 1, size.height > 1 else {
            return
        }

        let rowCount = 5
        let gap: CGFloat = 8
        let inset = CGSize(width: 18, height: 18)
        let rowHeight = max(34, (size.height - inset.height * 2 - gap * CGFloat(rowCount - 1)) / CGFloat(rowCount))

        for index in 0..<rowCount {
            let y = inset.height + CGFloat(index) * (rowHeight + gap)
            let rect = CGRect(x: inset.width, y: y, width: size.width - inset.width * 2, height: rowHeight)
            let row = SKShapeNode(rect: rect, cornerRadius: 10)
            row.fillColor = NSColor(calibratedRed: 0.22, green: 0.40, blue: 0.14, alpha: index.isMultiple(of: 2) ? 0.20 : 0.14)
            row.strokeColor = NSColor(calibratedWhite: 1, alpha: 0.06)
            row.lineWidth = 1
            fieldNode.addChild(row)

            addFurrows(in: rect, rowIndex: index)
        }
    }

    func updateActivity(matureCount: Int, recentHitCount: Int) {
        if matureCount > lastMatureCount {
            emitSparkles(count: min(10, matureCount - lastMatureCount + 3), color: NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.18, alpha: 0.9))
        }
        if recentHitCount > lastRecentHitCount {
            emitSparkles(count: min(8, recentHitCount - lastRecentHitCount + 2), color: NSColor(calibratedRed: 0.62, green: 1.0, blue: 0.36, alpha: 0.75))
        }

        lastMatureCount = matureCount
        lastRecentHitCount = recentHitCount
    }

    private func addFurrows(in rect: CGRect, rowIndex: Int) {
        let furrowCount = 9
        for index in 0..<furrowCount {
            let x = rect.minX + CGFloat(index + 1) * rect.width / CGFloat(furrowCount + 1)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x, y: rect.minY + 7))
            path.addLine(to: CGPoint(x: x + CGFloat((rowIndex + index).isMultiple(of: 2) ? 10 : -10), y: rect.maxY - 7))

            let furrow = SKShapeNode(path: path)
            furrow.strokeColor = NSColor(calibratedRed: 0.15, green: 0.25, blue: 0.09, alpha: 0.16)
            furrow.lineWidth = 2
            furrow.lineCap = .round
            fieldNode.addChild(furrow)
        }
    }

    private func emitSparkles(count: Int, color: NSColor) {
        guard size.width > 1, size.height > 1 else {
            return
        }

        for _ in 0..<count {
            let node = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.5...5.5))
            node.fillColor = color
            node.strokeColor = .clear
            let minX = min(size.width / 2, 36)
            let maxX = max(minX, size.width - minX)
            let minY = min(size.height / 2, 34)
            let maxY = max(minY, size.height - minY)
            node.position = CGPoint(
                x: CGFloat.random(in: minX...maxX),
                y: CGFloat.random(in: minY...maxY)
            )
            node.alpha = 0
            particleNode.addChild(node)

            let rise = SKAction.moveBy(x: CGFloat.random(in: -18...18), y: CGFloat.random(in: 18...42), duration: Double.random(in: 0.65...1.05))
            rise.timingMode = .easeOut
            node.run(
                .sequence([
                    .group([.fadeIn(withDuration: 0.08), .scale(to: 1.25, duration: 0.12)]),
                    .group([rise, .fadeOut(withDuration: 0.8)]),
                    .removeFromParent()
                ])
            )
        }
    }
}
