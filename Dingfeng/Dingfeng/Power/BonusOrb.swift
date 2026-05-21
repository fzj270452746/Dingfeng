//
//  BonusOrb.swift
//  Peak
//

import SpriteKit

/// Categories of bonus effects available
enum BonusKind {
    case accelerate
    case decelerate
    case suspend
    case sweepTop
    case randomReward
}

protocol BonusOrbNotifier: AnyObject {
    func bonusOrbActivated(kind: BonusKind)
}

/// A collectible orb that falls and grants a bonus effect when tapped
class BonusOrb: SKShapeNode {

    var bonusVariant: BonusKind
    weak var powerUpDelegate: BonusOrbNotifier?

    private var hasTriggered: Bool = false
    private var orbRadius: CGFloat

    /// Computed description of the bonus for display
    var bonusDescription: String {
        switch bonusVariant {
        case .accelerate:    return "Speed Boost"
        case .decelerate:    return "Slow Motion"
        case .suspend:       return "Time Freeze"
        case .sweepTop:      return "Clear Layer"
        case .randomReward:  return "Lucky Spin"
        }
    }

    init(type: BonusKind, size: CGFloat) {
        self.bonusVariant = type
        self.orbRadius = size

        let arc = UIBezierPath(
            arcCenter: .zero,
            radius: size / 2,
            startAngle: 0,
            endAngle: .pi * 2,
            clockwise: true
        )
        super.init()

        self.path = arc.cgPath
        configureLook(for: type)

        lineWidth = 2.0
        zPosition = 100

        initializeOrb()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Visual styling based on bonus category
    private func configureLook(for kind: BonusKind) {
        switch kind {
        case .accelerate:
            fillColor = UIColor.systemRed
            strokeColor = UIColor.white
        case .decelerate:
            fillColor = UIColor.systemBlue
            strokeColor = UIColor.white
        case .suspend:
            fillColor = UIColor.systemTeal
            strokeColor = UIColor.white
        case .sweepTop:
            fillColor = UIColor.systemGreen
            strokeColor = UIColor.white
        case .randomReward:
            fillColor = UIColor.systemPurple
            strokeColor = UIColor.systemYellow
        }
    }

    /// Sets up physics, pulse animation, rotation, and trail particles
    private func initializeOrb() {
        isUserInteractionEnabled = true

        let expand = SKAction.scale(to: 1.2, duration: 0.8)
        let contract = SKAction.scale(to: 1.0, duration: 0.8)
        let breathe = SKAction.repeatForever(SKAction.sequence([expand, contract]))
        run(breathe)

        let spin = SKAction.rotate(byAngle: .pi * 2, duration: 2.0)
        run(SKAction.repeatForever(spin))

        physicsBody = SKPhysicsBody(circleOfRadius: orbRadius / 2)
        physicsBody?.isDynamic = true
        physicsBody?.affectedByGravity = true
        physicsBody?.categoryBitMask = CollisionMask.powerUp
        physicsBody?.contactTestBitMask = CollisionMask.empty

        attachTrailEmitter()
    }

    /// Adds a subtle trailing particle effect behind the orb
    private func attachTrailEmitter() {
        let trailNode = SKEmitterNode()
        trailNode.particleBirthRate = 12
        trailNode.particleLifetime = 0.6
        trailNode.particleLifetimeRange = 0.2
        trailNode.particleSpeed = 5
        trailNode.particleSpeedRange = 3
        trailNode.emissionAngleRange = .pi * 2
        trailNode.particleAlpha = 0.5
        trailNode.particleAlphaSpeed = -0.8
        trailNode.particleScale = 0.15
        trailNode.particleScaleSpeed = -0.15
        trailNode.particleColor = fillColor
        trailNode.particleColorBlendFactor = 1.0
        trailNode.targetNode = self.scene ?? self
        trailNode.zPosition = -1
        addChild(trailNode)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        guard !hasTriggered else { return }
        hasTriggered = true
        triggerBonus()
    }

    /// Fires the bonus effect and removes the orb with animation
    private func triggerBonus() {
        powerUpDelegate?.bonusOrbActivated(kind: bonusVariant)
        emitActivationBurst()

        let vanish = SKAction.sequence([
            SKAction.group([
                SKAction.fadeOut(withDuration: 0.2),
                SKAction.scale(to: 2.0, duration: 0.2)
            ]),
            SKAction.removeFromParent()
        ])
        run(vanish)
    }

    /// Radiates particle burst on activation
    private func emitActivationBurst() {
        guard let container = parent else { return }

        let palette: [UIColor] = {
            switch bonusVariant {
            case .accelerate:
                return [.systemRed, .systemOrange, .systemYellow]
            case .decelerate:
                return [.systemBlue, UIColor(red: 0, green: 1, blue: 1, alpha: 1), .white]
            case .suspend:
                return [.systemTeal, .white, UIColor(red: 0, green: 1, blue: 1, alpha: 1)]
            case .sweepTop:
                return [.systemGreen, .systemYellow, .white]
            case .randomReward:
                return [.systemPurple, .systemPink, .systemYellow]
            }
        }()

        let particleCount = 8
        let spread: CGFloat = 30

        (0..<particleCount).forEach { idx in
            let theta = (CGFloat(idx) / CGFloat(particleCount)) * .pi * 2
            let dx = cos(theta) * spread
            let dy = sin(theta) * spread

            let dot = SKShapeNode(circleOfRadius: 3)
            dot.fillColor = palette.randomElement() ?? .white
            dot.strokeColor = .clear
            dot.position = position
            dot.zPosition = 50

            container.addChild(dot)
            dot.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: dx, y: dy, duration: 0.3),
                    SKAction.fadeOut(withDuration: 0.3),
                    SKAction.scale(to: 0, duration: 0.3)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }
}
