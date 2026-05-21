//
//  MahjongBlock.swift
//  Peak
//
//  Interactive tile element for the arena
//

import SpriteKit
import UIKit

/// Reason a block was removed from play
enum BlockClearCause {
    /// Cleared through gameplay scoring
    case earned
    /// Removed via dismiss action without scoring
    case discarded
}

protocol BlockEventReceiver: AnyObject {
    func blockWasCleared(_ block: MahjongBlock, cause: BlockClearCause)
    /// Notify arena to clear surrounding blocks after explosive detonation
    func explosiveBlockDetonated(_ block: MahjongBlock)
}

/// Classification of block behavior
enum BlockVariant {
    case standard
    case doubler
    case explosive
    case barrier
}

/// Configurable animation parameters for blocks
struct BlockAnimationConfig {
    var tapScaleUp: CGFloat = 1.1
    var tapScaleDuration: TimeInterval = 0.1
    var clearSpinAngle: CGFloat = .pi * 1.5
    var clearExpandScale: CGFloat = 1.3
    var clearDuration: TimeInterval = 0.3
    var idleBobAmplitude: CGFloat = 2.0
    var idleBobPeriod: TimeInterval = 2.0
    var burstParticleCount: Int = 16
    var sparkleCount: Int = 8
}

/// Single interactive mahjong block in the arena
class MahjongBlock: SKSpriteNode {

    // MARK: - Properties

    /// Current play style context
    var playStyle: PlayStyle = .traditional

    /// Numerical rank for scoring and match logic (1-9)
    var facePoints: Int

    /// Digit displayed on the block face in match mode (1-9)
    var shownDigit: Int = 1

    /// Whether the shown digit aligns with the face rank
    var isDigitAligned: Bool = true

    /// Current number of taps received
    var tapProgress: Int = 0

    /// Visual asset data for this block
    var assetData: MahjongTileAsset

    /// Behavioral classification
    var variant: BlockVariant = .standard

    /// Number of taps required to clear
    var tapsNeeded: Int {
        switch variant {
        case .barrier:
            return facePoints + 2
        default:
            return facePoints
        }
    }

    /// Whether this block doubles score
    var isDoublerBlock: Bool { variant == .doubler }

    /// Whether this block triggers area damage
    var isExplosiveBlock: Bool { variant == .explosive }

    /// Whether this block is a barrier type
    var isBarrierBlock: Bool { variant == .barrier }

    private var auraNode: SKShapeNode?
    weak var blockReceiver: BlockEventReceiver?
    private var counterDisplay: SKLabelNode?
    private var outlineDisplay: SKLabelNode?
    private var frameDecoration: SKShapeNode?
    private var isBeingCleared: Bool = false
    private var dismissControl: SKNode?
    private var alignmentIndicator: SKShapeNode?

    private let animConfig = BlockAnimationConfig()

    // MARK: - Initialization

    init(
        assetData: MahjongTileAsset,
        dimensions: CGSize,
        variant: BlockVariant = .standard,
        playStyle: PlayStyle = .traditional,
        shownDigit: Int? = nil,
        facePoints: Int? = nil
    ) {
        self.assetData = assetData
        self.playStyle = playStyle
        self.facePoints = facePoints ?? assetData.faceRank
        self.shownDigit = shownDigit ?? assetData.faceRank
        self.isDigitAligned = self.facePoints == self.shownDigit
        self.variant = variant

        let renderedImage: UIImage
        if let artworkSource = assetData.artwork {
            renderedImage = MahjongBlock.clipToRoundedRect(source: artworkSource, radius: 6, targetSize: dimensions)
        } else {
            renderedImage = MahjongBlock.generateFallbackImage(dimensions: dimensions, rank: assetData.faceRank)
        }

        let spriteTexture = SKTexture(image: renderedImage)
        super.init(texture: spriteTexture, color: .clear, size: dimensions)

        initializeBlock()

        switch variant {
        case .doubler:
            applyDoublerVisuals(dimensions: dimensions)
        case .explosive:
            applyExplosiveVisuals(dimensions: dimensions)
        case .barrier:
            applyBarrierVisuals(dimensions: dimensions)
        case .standard:
            break
        }

        if playStyle == .pairElimination {
            configureMatchInterface(dimensions: dimensions)
        }

        // Start idle bobbing animation
        beginIdleBob()
    }

    /// Clip an image to rounded rectangle
    private static func clipToRoundedRect(source: UIImage, radius: CGFloat, targetSize: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            let bounds = CGRect(origin: .zero, size: targetSize)
            UIBezierPath(roundedRect: bounds, cornerRadius: radius).addClip()
            source.draw(in: bounds)
        }
    }

    /// Generate a colored placeholder when artwork is missing
    private static func generateFallbackImage(dimensions: CGSize, rank: Int) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: dimensions)
        return renderer.image { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(origin: .zero, size: dimensions))

            let label = "\(rank)"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: dimensions.height * 0.3, weight: .bold),
                .foregroundColor: UIColor.white
            ]
            let attributed = NSAttributedString(string: label, attributes: attrs)
            let labelSize = attributed.size()
            let drawRect = CGRect(
                x: (dimensions.width - labelSize.width) / 2,
                y: (dimensions.height - labelSize.height) / 2,
                width: labelSize.width,
                height: labelSize.height
            )
            attributed.draw(in: drawRect)
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func initializeBlock() {
        isUserInteractionEnabled = true
        anchorPoint = CGPoint(x: 0.5, y: 0.0)
        zPosition = 10

        buildCounterDisplay()

        let collisionPath = UIBezierPath(rect: CGRect(
            x: -size.width / 2,
            y: 0,
            width: size.width,
            height: size.height
        ))
        physicsBody = SKPhysicsBody(polygonFrom: collisionPath.cgPath)
        physicsBody?.isDynamic = true
        physicsBody?.affectedByGravity = true
        physicsBody?.categoryBitMask = CollisionMask.tile
        physicsBody?.contactTestBitMask = CollisionMask.container
    }

    /// Subtle idle bobbing animation
    private func beginIdleBob() {
        let bobUp = SKAction.moveBy(x: 0, y: animConfig.idleBobAmplitude, duration: animConfig.idleBobPeriod / 2)
        bobUp.timingMode = .easeInEaseOut
        let bobDown = SKAction.moveBy(x: 0, y: -animConfig.idleBobAmplitude, duration: animConfig.idleBobPeriod / 2)
        bobDown.timingMode = .easeInEaseOut
        let bobCycle = SKAction.sequence([bobUp, bobDown])
        run(SKAction.repeatForever(bobCycle), withKey: "idleBob")
    }

    /// Doubler tile golden border effect
    private func applyDoublerVisuals(dimensions: CGSize) {
        let edgeRect = CGRect(x: -dimensions.width / 2, y: 0, width: dimensions.width, height: dimensions.height)
        let edgePath = UIBezierPath(roundedRect: edgeRect, cornerRadius: 6)

        auraNode = SKShapeNode(path: edgePath.cgPath)
        auraNode?.fillColor = .clear
        auraNode?.strokeColor = UIColor.systemYellow
        auraNode?.lineWidth = 4.0
        auraNode?.zPosition = 15
        auraNode?.position = .zero

        let breathe = SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.02, duration: 0.8),
            SKAction.scale(to: 0.98, duration: 0.8)
        ]))
        auraNode?.run(breathe)

        if let aura = auraNode { addChild(aura) }

        let tint = SKShapeNode(path: edgePath.cgPath)
        tint.fillColor = UIColor.systemYellow.withAlphaComponent(0.15)
        tint.strokeColor = .clear
        tint.zPosition = 14
        tint.position = .zero
        addChild(tint)
    }

    /// Explosive tile orange border
    private func applyExplosiveVisuals(dimensions: CGSize) {
        let bounds = CGRect(x: -dimensions.width / 2, y: 0, width: dimensions.width, height: dimensions.height)
        let shape = UIBezierPath(roundedRect: bounds, cornerRadius: 6)
        auraNode = SKShapeNode(path: shape.cgPath)
        auraNode?.fillColor = .clear
        auraNode?.strokeColor = UIColor.systemOrange
        auraNode?.lineWidth = 4
        auraNode?.zPosition = 15
        if let aura = auraNode { addChild(aura) }
    }

    /// Barrier tile red tinted border
    private func applyBarrierVisuals(dimensions: CGSize) {
        let bounds = CGRect(x: -dimensions.width / 2, y: 0, width: dimensions.width, height: dimensions.height)
        let shape = UIBezierPath(roundedRect: bounds, cornerRadius: 6)
        auraNode = SKShapeNode(path: shape.cgPath)
        auraNode?.fillColor = UIColor.systemRed.withAlphaComponent(0.12)
        auraNode?.strokeColor = UIColor.systemRed
        auraNode?.lineWidth = 3
        auraNode?.zPosition = 15
        if let aura = auraNode { addChild(aura) }
    }

    /// Build the tap counter and outline labels
    private func buildCounterDisplay() {
        outlineDisplay = SKLabelNode(fontNamed: "Avenir-Black")
        outlineDisplay?.fontSize = 36
        outlineDisplay?.fontColor = .black
        outlineDisplay?.zPosition = 19
        outlineDisplay?.position = CGPoint(x: 0, y: size.height / 2 - 20)
        outlineDisplay?.horizontalAlignmentMode = .center
        outlineDisplay?.verticalAlignmentMode = .center

        counterDisplay = SKLabelNode(fontNamed: "Avenir-Black")
        counterDisplay?.fontSize = 32
        counterDisplay?.fontColor = .white
        counterDisplay?.zPosition = 20
        counterDisplay?.position = CGPoint(x: 0, y: size.height / 2 - 20)
        counterDisplay?.horizontalAlignmentMode = .center
        counterDisplay?.verticalAlignmentMode = .center

        refreshCounterText()

        if let outline = outlineDisplay { addChild(outline) }
        if let counter = counterDisplay { addChild(counter) }
    }

    /// Configure match challenge mode interface elements
    private func configureMatchInterface(dimensions: CGSize) {
        counterDisplay?.fontSize = 34
        outlineDisplay?.fontSize = 38
        refreshCounterText()
        installDismissControl(dimensions: dimensions)
        installAlignmentIndicator(dimensions: dimensions)
    }

    /// Install the dismiss (X) button for match mode
    private func installDismissControl(dimensions: CGSize) {
        let controlSize: CGFloat = min(dimensions.width, dimensions.height) * 0.28
        let wrapper = SKNode()
        wrapper.name = "dismissControl"
        wrapper.zPosition = 25
        wrapper.position = CGPoint(
            x: dimensions.width / 2 - controlSize * 0.35,
            y: dimensions.height - controlSize * 0.35
        )

        let background = SKShapeNode(circleOfRadius: controlSize / 2)
        background.fillColor = UIColor.systemRed.withAlphaComponent(0.92)
        background.strokeColor = .white
        background.lineWidth = 1.5
        wrapper.addChild(background)

        let symbol = SKLabelNode(fontNamed: "Avenir-Black")
        symbol.text = "×"
        symbol.fontSize = controlSize * 0.85
        symbol.fontColor = .white
        symbol.verticalAlignmentMode = .center
        symbol.horizontalAlignmentMode = .center
        symbol.position = CGPoint(x: 0, y: -controlSize * 0.06)
        wrapper.addChild(symbol)

        addChild(wrapper)
        dismissControl = wrapper
    }

    /// Install alignment indicator border for match mode
    private func installAlignmentIndicator(dimensions: CGSize) {
        let rect = CGRect(x: -dimensions.width / 2, y: 0, width: dimensions.width, height: dimensions.height)
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 6)
        alignmentIndicator = SKShapeNode(path: path.cgPath)
        alignmentIndicator?.fillColor = .clear
        alignmentIndicator?.lineWidth = 3
        alignmentIndicator?.zPosition = 12
        refreshAlignmentIndicator()
        if let indicator = alignmentIndicator { addChild(indicator) }
    }

    /// Update alignment indicator color based on match state
    private func refreshAlignmentIndicator() {
        if isDigitAligned {
            alignmentIndicator?.strokeColor = UIColor.systemGreen.withAlphaComponent(0.85)
        } else {
            alignmentIndicator?.strokeColor = UIColor.systemOrange.withAlphaComponent(0.9)
        }
    }

    /// Check if a touch point is within the dismiss control
    private func touchHitsDismissControl(_ point: CGPoint) -> Bool {
        guard let control = dismissControl else { return false }
        let localPoint = control.convert(point, from: self)
        let hitRadius = control.calculateAccumulatedFrame().width / 2
        return hypot(localPoint.x, localPoint.y) <= hitRadius + 4
    }

    /// Refresh the counter label text based on game state
    func refreshCounterText() {
        if playStyle == .pairElimination {
            let displayText = "\(shownDigit)"
            counterDisplay?.text = displayText
            outlineDisplay?.text = displayText
            if isDigitAligned {
                counterDisplay?.fontColor = .systemGreen
                outlineDisplay?.fontColor = .black
            } else {
                counterDisplay?.fontColor = .systemOrange
                outlineDisplay?.fontColor = .black
            }
            refreshAlignmentIndicator()
            return
        }

        let remaining = tapsNeeded - tapProgress
        let displayText = "\(max(0, remaining))"
        counterDisplay?.text = displayText
        outlineDisplay?.text = displayText
        if isBarrierBlock {
            counterDisplay?.fontColor = remaining > 0 ? .systemRed : .green
        } else if isExplosiveBlock {
            counterDisplay?.fontColor = remaining > 0 ? .systemOrange : .green
        } else {
            counterDisplay?.fontColor = remaining > 0 ? .white : .green
        }
        outlineDisplay?.fontColor = remaining > 0 ? .black : .darkGray
    }

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        guard let touch = touches.first, !isBeingCleared else { return }
        let contactPoint = touch.location(in: self)

        if playStyle == .pairElimination {
            processMatchTouch(at: contactPoint)
            return
        }

        tapProgress += 1
        animateTapFeedback()
        triggerHapticFeedback()
        refreshCounterText()

        if tapProgress >= tapsNeeded && !isBeingCleared {
            clearBlock(cause: .earned)
        }
    }

    /// Handle touch input during match challenge mode
    private func processMatchTouch(at contactPoint: CGPoint) {
        if touchHitsDismissControl(contactPoint) {
            animateTapFeedback()
            clearBlock(cause: .discarded)
            return
        }

        guard isDigitAligned else {
            performMismatchShake()
            return
        }

        animateTapFeedback()
        clearBlock(cause: .earned)
    }

    /// Shake feedback for mismatched touch
    private func performMismatchShake() {
        let wobble = SKAction.sequence([
            SKAction.moveBy(x: -6, y: 0, duration: 0.04),
            SKAction.moveBy(x: 12, y: 0, duration: 0.08),
            SKAction.moveBy(x: -6, y: 0, duration: 0.04)
        ])
        run(wobble)
    }

    /// Visual feedback when block is tapped
    private func animateTapFeedback() {
        let expand = SKAction.scale(to: animConfig.tapScaleUp, duration: animConfig.tapScaleDuration)
        let contract = SKAction.scale(to: 1.0, duration: animConfig.tapScaleDuration)
        run(SKAction.sequence([expand, contract]))

        let tintOn = SKAction.colorize(with: .yellow, colorBlendFactor: 0.3, duration: 0.1)
        let tintOff = SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.1)
        run(SKAction.sequence([tintOn, tintOff]))
    }

    /// Trigger haptic feedback on tap
    private func triggerHapticFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }

    // MARK: - Removal

    /// Clear this block from the arena with animation
    func clearBlock(cause: BlockClearCause = .earned) {
        guard !isBeingCleared else { return }
        isBeingCleared = true

        removeAction(forKey: "idleBob")
        physicsBody?.isDynamic = false

        emitBurstParticles()

        if cause == .earned {
            showScorePopup()
        }

        let expandPhase = SKAction.scale(to: animConfig.clearExpandScale, duration: 0.1)
        let shrinkPhase = SKAction.scale(to: 0.0, duration: 0.2)
        let spinPhase = SKAction.rotate(byAngle: animConfig.clearSpinAngle, duration: animConfig.clearDuration)
        let vanish = SKAction.fadeOut(withDuration: animConfig.clearDuration)
        let cleanup = SKAction.removeFromParent()

        let clearSequence = SKAction.sequence([
            expandPhase,
            SKAction.group([shrinkPhase, spinPhase, vanish]),
            SKAction.run { [weak self] in
                guard let self = self else { return }
                if self.isExplosiveBlock {
                    self.blockReceiver?.explosiveBlockDetonated(self)
                }
                self.blockReceiver?.blockWasCleared(self, cause: cause)
            },
            cleanup
        ])

        run(clearSequence)
    }

    /// Emit burst particles on block clear
    private func emitBurstParticles() {
        guard let container = parent else { return }

        let palette: [UIColor] = [
            .systemYellow,
            .systemOrange,
            .systemRed,
            .white,
            UIColor(red: 1.0, green: 0.8, blue: 0.0, alpha: 1.0)
        ]

        // Radial particle burst
        for idx in 0..<animConfig.burstParticleCount {
            let theta = (CGFloat(idx) / CGFloat(animConfig.burstParticleCount)) * .pi * 2
            let baseTravel = size.width * 1.2
            let jitter = CGFloat.random(in: 0.7...1.3)
            let travel = baseTravel * jitter
            let dx = cos(theta) * travel
            let dy = sin(theta) * travel

            let dotRadius = CGFloat.random(in: 3...6)
            let dot = SKShapeNode(circleOfRadius: dotRadius)
            dot.fillColor = palette.randomElement() ?? .systemYellow
            dot.strokeColor = .clear
            dot.position = position
            dot.zPosition = 50
            dot.alpha = 1.0

            container.addChild(dot)

            let drift = SKAction.moveBy(x: dx, y: dy, duration: 0.5)
            drift.timingMode = .easeOut
            let dissolve = SKAction.fadeOut(withDuration: 0.5)
            let shrink = SKAction.scale(to: 0.0, duration: 0.5)
            let discard = SKAction.removeFromParent()

            dot.run(SKAction.sequence([
                SKAction.group([drift, dissolve, shrink]),
                discard
            ]))
        }

        // Sparkle overlay particles
        for _ in 0..<animConfig.sparkleCount {
            let spark = SKShapeNode(circleOfRadius: 2)
            spark.fillColor = .white
            spark.strokeColor = .clear
            spark.position = position
            spark.zPosition = 51
            spark.alpha = 1.0

            container.addChild(spark)

            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: size.width * 0.4...size.width * 0.8)
            let sparkDx = cos(angle) * dist
            let sparkDy = sin(angle) * dist

            let sparkMove = SKAction.moveBy(x: sparkDx, y: sparkDy, duration: 0.25)
            sparkMove.timingMode = .easeOut
            let sparkFade = SKAction.fadeOut(withDuration: 0.25)
            let sparkShrink = SKAction.scale(to: 0.0, duration: 0.25)
            let sparkDiscard = SKAction.removeFromParent()

            spark.run(SKAction.sequence([
                SKAction.group([sparkMove, sparkFade, sparkShrink]),
                sparkDiscard
            ]))
        }

        // White flash burst
        let flashShape = SKShapeNode(rect: CGRect(
            x: -size.width / 2,
            y: 0,
            width: size.width,
            height: size.height
        ))
        flashShape.fillColor = .white
        flashShape.strokeColor = .clear
        flashShape.position = position
        flashShape.zPosition = 49
        flashShape.alpha = 0.8

        container.addChild(flashShape)

        let flashGrow = SKAction.scale(to: 1.5, duration: 0.1)
        let flashVanish = SKAction.fadeOut(withDuration: 0.2)
        let flashDiscard = SKAction.removeFromParent()
        flashShape.run(SKAction.sequence([
            flashGrow,
            SKAction.group([flashVanish, SKAction.scale(to: 0.0, duration: 0.2)]),
            flashDiscard
        ]))
    }

    /// Show floating score text popup on clear
    private func showScorePopup() {
        guard let container = parent else { return }

        let pointValue = facePoints * 10
        let popupLabel = SKLabelNode(fontNamed: "Avenir-Black")
        popupLabel.text = "+\(pointValue)"
        popupLabel.fontSize = 22
        popupLabel.fontColor = isDoublerBlock ? .systemYellow : .white
        popupLabel.position = CGPoint(x: position.x, y: position.y + size.height + 5)
        popupLabel.zPosition = 100
        popupLabel.alpha = 1.0

        let outlinePopup = SKLabelNode(fontNamed: "Avenir-Black")
        outlinePopup.text = "+\(pointValue)"
        outlinePopup.fontSize = 24
        outlinePopup.fontColor = .black
        outlinePopup.position = popupLabel.position
        outlinePopup.zPosition = 99
        outlinePopup.alpha = 0.6

        container.addChild(outlinePopup)
        container.addChild(popupLabel)

        let floatUp = SKAction.moveBy(x: 0, y: 40, duration: 0.8)
        floatUp.timingMode = .easeOut
        let fadeAway = SKAction.fadeOut(withDuration: 0.6)
        let purge = SKAction.removeFromParent()

        let popupSequence = SKAction.sequence([
            SKAction.group([floatUp, fadeAway]),
            purge
        ])

        popupLabel.run(popupSequence)
        outlinePopup.run(popupSequence)
    }

    /// Bottom edge Y coordinate of the block
    func bottomEdgeY() -> CGFloat {
        return position.y
    }

    /// Top edge Y coordinate of the block
    func topEdgeY() -> CGFloat {
        return position.y + size.height
    }
}

// MARK: - Collision Bitmask Definitions

struct CollisionMask {
    static let empty: UInt32 = 0
    static let tile: UInt32 = 0b1
    static let container: UInt32 = 0b10
    static let powerUp: UInt32 = 0b100
}
