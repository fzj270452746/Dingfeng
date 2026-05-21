//
//  TileArenaScene.swift
//  Peak
//
//  Refactored arena controller for mahjong block gameplay
//

import SpriteKit

/// Threat assessment stages for the play area
enum ThreatStage: Equatable {
    case calm
    case elevated
    case severe
}

protocol ArenaEventHandler: AnyObject {
    func arenaDidConclude(finalPoints: Int)
    func pointsDidChange(_ points: Int)
    func elapsedTimeDidTick(_ seconds: TimeInterval)
    func displayBonusNotice(_ text: String)
    func threatStageDidShift(_ stage: ThreatStage)
}

/// Tracks real-time gameplay statistics
struct ArenaStatistics {
    var blocksCleared: Int = 0
    var consecutiveClears: Int = 0
    var bestCombo: Int = 0
    var totalBonusPoints: Int = 0
    var orbsCollected: Int = 0

    mutating func registerClear() {
        blocksCleared += 1
        consecutiveClears += 1
        if consecutiveClears > bestCombo {
            bestCombo = consecutiveClears
        }
    }

    mutating func breakCombo() {
        consecutiveClears = 0
    }

    mutating func addBonusPoints(_ pts: Int) {
        totalBonusPoints += pts
    }
}

/// Primary SpriteKit scene managing the tile arena
class TileArenaScene: SKScene {

    weak var eventHandler: ArenaEventHandler?

    /// Current challenge parameters
    var challengeLevel: ChallengeLevel = PlayerPreferences.selectedDifficulty

    /// Active play style
    var playStyle: PlayStyle = PlayerPreferences.selectedGameMode

    private var arenaFrame: CGRect = .zero
    private var activeBlocks: [MahjongBlock] = []
    private var bonusOrbs: [BonusOrb] = []

    private var currentPoints: Int = 0 {
        didSet { eventHandler?.pointsDidChange(currentPoints) }
    }

    private var arenaStats = ArenaStatistics()
    private var lastClearTimestamp: TimeInterval = 0
    private let comboWindowDuration: TimeInterval = 2.5

    // GCD-based scheduling instead of Timer
    private var dropScheduler: DispatchSourceTimer?
    private var orbScheduler: DispatchSourceTimer?
    private var gravityResetWork: DispatchWorkItem?
    private var unfreezeWork: DispatchWorkItem?

    private var chronometer: Timer?
    private var sessionOrigin: Date?
    private var accumulatedSeconds: TimeInterval = 0

    private var dropCadence: TimeInterval = 2.0
    private var minimumCadence: TimeInterval = 0.8
    private var cadenceDecay: TimeInterval = 0.05
    private var gravityFactor: CGFloat = 1.0

    private var isArenaActive: Bool = false
    private var hasArenaEnded: Bool = false
    private var isDropHalted: Bool = false

    private var activeThreat: ThreatStage = .calm
    private var alertBoundary: SKShapeNode?
    private var threatOverlay: SKShapeNode?
    private var decorativeBorder: SKNode?
    private var wallSegments: [SKNode] = []

    /// Arena edge insets
    private enum ArenaPadding {
        static let sideInset: CGFloat = 12
        static let floorInset: CGFloat = 12
        static let ceilingInset: CGFloat = 12
    }

    /// Overflow threshold Y coordinate
    private var overflowThreshold: CGFloat {
        arenaFrame.maxY
    }

    private var blockDimensions: CGSize {
        let w = arenaFrame.width * 0.15
        let h = w * 1.40
        return CGSize(width: w, height: h)
    }

    /// Probability that display matches face value in match mode
    private let alignmentProbability: Double = 0.52

    private let availableBonuses: [BonusKind] = [
        .accelerate, .decelerate, .suspend, .sweepTop, .randomReward
    ]

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        injectDifficultyParameters()
        configureArena()
        configurePhysicsWorld()
        assembleWalls()
        installAlertBoundary()
        beginSession()
    }

    override func update(_ currentTime: TimeInterval) {
        guard isArenaActive, !hasArenaEnded else { return }
        enforceBlockBounds()
        detectOverflow()
        evaluateThreat()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 0, size.height > 0 else { return }
        recalculateArenaFrame()
        reconstructWalls()
        renderDecorations()
        repositionAlertBoundary()
    }

    // MARK: - Configuration

    /// Inject difficulty-specific parameters into scene state
    private func injectDifficultyParameters() {
        dropCadence = challengeLevel.baseDropInterval
        minimumCadence = challengeLevel.floorDropInterval
        cadenceDecay = challengeLevel.dropAcceleration
        gravityFactor = challengeLevel.weightFactor
        traceEvent("Difficulty injected: cadence=\(dropCadence), gravity=\(gravityFactor)")
    }

    /// Set up the physics simulation parameters
    func configurePhysicsWorld() {
        let baseGravityVector: CGFloat = -3.0
        physicsWorld.gravity = CGVector(dx: 0, dy: baseGravityVector * gravityFactor)
        physicsWorld.contactDelegate = self
        traceEvent("Physics configured: gravity=\(physicsWorld.gravity)")
    }

    private func configureArena() {
        backgroundColor = .clear
        isUserInteractionEnabled = true
        recalculateArenaFrame()
    }

    private func recalculateArenaFrame() {
        let lateral = ArenaPadding.sideInset
        let floor = ArenaPadding.floorInset
        let ceiling = ArenaPadding.ceilingInset
        arenaFrame = CGRect(
            x: lateral,
            y: floor,
            width: max(0, size.width - lateral * 2),
            height: max(0, size.height - floor - ceiling)
        )
    }

    private func assembleWalls() {
        recalculateArenaFrame()
        reconstructWalls()
        renderDecorations()
    }

    /// Compute safe movement bounds for block centers
    private func blockMovementBounds() -> (leftEdge: CGFloat, rightEdge: CGFloat, bottomEdge: CGFloat, topEdge: CGFloat) {
        let halfWidth = blockDimensions.width / 2
        let padding: CGFloat = 3
        return (
            arenaFrame.minX + halfWidth + padding,
            arenaFrame.maxX - halfWidth - padding,
            arenaFrame.minY + padding,
            arenaFrame.maxY - blockDimensions.height - padding
        )
    }

    /// Rebuild all physics boundary segments
    private func reconstructWalls() {
        wallSegments.forEach { $0.removeFromParent() }
        wallSegments.removeAll()
        guard arenaFrame.width > 0, arenaFrame.height > 0 else { return }

        let corners = [
            (CGPoint(x: arenaFrame.minX, y: arenaFrame.minY), CGPoint(x: arenaFrame.maxX, y: arenaFrame.minY)),
            (CGPoint(x: arenaFrame.minX, y: arenaFrame.minY), CGPoint(x: arenaFrame.minX, y: arenaFrame.maxY)),
            (CGPoint(x: arenaFrame.maxX, y: arenaFrame.minY), CGPoint(x: arenaFrame.maxX, y: arenaFrame.maxY)),
            (CGPoint(x: arenaFrame.minX, y: arenaFrame.maxY), CGPoint(x: arenaFrame.maxX, y: arenaFrame.maxY))
        ]
        for (origin, terminus) in corners {
            let segment = fabricateWallSegment(from: origin, to: terminus)
            wallSegments.append(segment)
        }
    }

    @discardableResult
    private func fabricateWallSegment(from origin: CGPoint, to terminus: CGPoint) -> SKNode {
        let wall = SKNode()
        wall.physicsBody = SKPhysicsBody(edgeFrom: origin, to: terminus)
        wall.physicsBody?.isDynamic = false
        wall.physicsBody?.categoryBitMask = CollisionMask.container
        wall.physicsBody?.contactTestBitMask = CollisionMask.tile
        wall.physicsBody?.collisionBitMask = CollisionMask.tile
        wall.physicsBody?.restitution = 0.05
        addChild(wall)
        return wall
    }

    /// Keep blocks within arena boundaries
    private func enforceBlockBounds() {
        guard !activeBlocks.isEmpty, arenaFrame.width > 0 else { return }
        let bounds = blockMovementBounds()
        let ceiling = arenaFrame.maxY - 3

        for block in activeBlocks {
            var coord = block.position
            var corrected = false

            if coord.x < bounds.leftEdge {
                coord.x = bounds.leftEdge
                block.physicsBody?.velocity = CGVector(dx: 0, dy: block.physicsBody?.velocity.dy ?? 0)
                corrected = true
            } else if coord.x > bounds.rightEdge {
                coord.x = bounds.rightEdge
                block.physicsBody?.velocity = CGVector(dx: 0, dy: block.physicsBody?.velocity.dy ?? 0)
                corrected = true
            }

            if coord.y < bounds.bottomEdge {
                coord.y = bounds.bottomEdge
                if let vertVel = block.physicsBody?.velocity.dy, vertVel < 0 {
                    block.physicsBody?.velocity = CGVector(dx: block.physicsBody?.velocity.dx ?? 0, dy: 0)
                }
                corrected = true
            }

            let blockCeiling = block.calculateAccumulatedFrame().maxY
            if blockCeiling > ceiling {
                coord.y = bounds.topEdge
                if let vertVel = block.physicsBody?.velocity.dy, vertVel > 0 {
                    block.physicsBody?.velocity = CGVector(dx: block.physicsBody?.velocity.dx ?? 0, dy: 0)
                }
                corrected = true
            }

            if corrected {
                block.position = coord
            }
        }
    }

    // MARK: - Decorative Border

    private func renderDecorations() {
        decorativeBorder?.removeFromParent()

        let region = arenaFrame
        let root = SKNode()
        root.zPosition = 3

        let basePath = UIBezierPath(roundedRect: region, cornerRadius: 18)
        let baseShape = SKShapeNode(path: basePath.cgPath)
        baseShape.fillColor = UIColor(red: 0.92, green: 0.78, blue: 0.48, alpha: 0.22)
        baseShape.strokeColor = UIColor(red: 0.55, green: 0.38, blue: 0.18, alpha: 0.35)
        baseShape.lineWidth = 2
        root.addChild(baseShape)

        let foliageHues: [UIColor] = [
            UIColor(red: 0.32, green: 0.62, blue: 0.28, alpha: 1),
            UIColor(red: 0.42, green: 0.72, blue: 0.32, alpha: 1),
            UIColor(red: 0.55, green: 0.78, blue: 0.25, alpha: 1)
        ]

        distributeFoliage(within: region, hues: foliageHues, container: root)

        let wavyPath = generateUndulatingBorder(rect: region, radius: 18)
        let borderOutline = SKShapeNode(path: wavyPath.cgPath)
        borderOutline.fillColor = .clear
        borderOutline.strokeColor = UIColor(red: 0.28, green: 0.52, blue: 0.22, alpha: 0.85)
        borderOutline.lineWidth = 3
        borderOutline.glowWidth = 1
        root.addChild(borderOutline)

        addChild(root)
        decorativeBorder = root
    }

    /// Place foliage sprites along arena perimeter
    private func distributeFoliage(within region: CGRect, hues: [UIColor], container: SKNode) {
        let interval: CGFloat = 14
        let bladeHeight: CGFloat = 10

        // Top edge
        var xPos = region.minX + 8
        while xPos < region.maxX - 8 {
            let wobble = sin(xPos * 0.08) * 2
            plantBlade(at: CGPoint(x: xPos, y: region.maxY + 2 + wobble), height: bladeHeight, hues: hues, container: container)
            xPos += interval
        }

        // Side edges
        var yPos = region.minY + 12
        while yPos < region.maxY - 20 {
            plantBlade(at: CGPoint(x: region.minX - 2, y: yPos), height: bladeHeight * 0.7, hues: hues, container: container, rotation: .pi / 2)
            plantBlade(at: CGPoint(x: region.maxX + 2, y: yPos), height: bladeHeight * 0.7, hues: hues, container: container, rotation: -.pi / 2)
            yPos += interval * 1.4
        }

        // Bottom edge
        let bottomSegments = Int(region.width / 18)
        for idx in 0..<bottomSegments {
            let fraction = CGFloat(idx) / CGFloat(max(bottomSegments - 1, 1))
            let bx = region.minX + 10 + fraction * (region.width - 20)
            plantBlade(at: CGPoint(x: bx, y: region.minY - 1), height: bladeHeight * 0.85, hues: hues, container: container, rotation: .pi)
        }
    }

    /// Render a single foliage cluster
    private func plantBlade(at anchor: CGPoint, height: CGFloat, hues: [UIColor], container: SKNode, rotation: CGFloat = 0) {
        let cluster = SKNode()
        cluster.position = anchor
        cluster.zRotation = rotation

        let offsets: [CGFloat] = [-3, 0, 3]
        for (idx, dx) in offsets.enumerated() {
            let stalk = SKShapeNode()
            let trace = CGMutablePath()
            trace.move(to: CGPoint(x: dx, y: 0))
            trace.addQuadCurve(
                to: CGPoint(x: dx + (idx == 1 ? 0 : (dx > 0 ? 2 : -2)), y: height),
                control: CGPoint(x: dx * 1.6, y: height * 0.55)
            )
            stalk.path = trace
            stalk.strokeColor = hues[idx % hues.count]
            stalk.lineWidth = 2.2
            stalk.lineCap = .round
            cluster.addChild(stalk)
        }
        container.addChild(cluster)
    }

    /// Generate an undulating border path
    private func generateUndulatingBorder(rect: CGRect, radius: CGFloat) -> UIBezierPath {
        let amplitude: CGFloat = 4
        let wavelength: CGFloat = 10
        let outline = UIBezierPath()

        outline.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        outline.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        outline.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + radius),
            controlPoint: CGPoint(x: rect.maxX, y: rect.minY)
        )

        var yTravel = rect.minY + radius
        while yTravel < rect.maxY - radius {
            let deviation = sin(yTravel / wavelength) * amplitude * 0.3
            outline.addLine(to: CGPoint(x: rect.maxX + deviation, y: yTravel))
            yTravel += wavelength
        }

        outline.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
            controlPoint: CGPoint(x: rect.maxX, y: rect.maxY)
        )

        var xTravel = rect.maxX - radius
        while xTravel > rect.minX + radius {
            let deviation = sin(xTravel / wavelength) * amplitude
            outline.addLine(to: CGPoint(x: xTravel, y: rect.maxY + deviation))
            xTravel -= wavelength
        }

        outline.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - radius),
            controlPoint: CGPoint(x: rect.minX, y: rect.maxY)
        )

        yTravel = rect.maxY - radius
        while yTravel > rect.minY + radius {
            let deviation = sin(yTravel / wavelength) * amplitude * 0.3
            outline.addLine(to: CGPoint(x: rect.minX - deviation, y: yTravel))
            yTravel -= wavelength
        }

        outline.addQuadCurve(
            to: CGPoint(x: rect.minX + radius, y: rect.minY),
            controlPoint: CGPoint(x: rect.minX, y: rect.minY)
        )
        outline.close()
        return outline
    }

    // MARK: - Alert Boundary (Danger Line)

    private func installAlertBoundary() {
        alertBoundary = SKShapeNode()
        alertBoundary?.strokeColor = UIColor.systemRed.withAlphaComponent(0.35)
        alertBoundary?.lineWidth = 2
        alertBoundary?.zPosition = 200
        alertBoundary?.isHidden = true
        if let boundary = alertBoundary { addChild(boundary) }

        threatOverlay = SKShapeNode()
        threatOverlay?.fillColor = UIColor.systemRed.withAlphaComponent(0)
        threatOverlay?.strokeColor = .clear
        threatOverlay?.zPosition = 1
        if let overlay = threatOverlay { addChild(overlay) }

        repositionAlertBoundary()
    }

    private func repositionAlertBoundary() {
        guard arenaFrame.height > 0 else { return }
        let thresholdY = arenaFrame.minY + arenaFrame.height * challengeLevel.alertThreshold
        let linePath = CGMutablePath()
        linePath.move(to: CGPoint(x: arenaFrame.minX + 4, y: thresholdY))
        linePath.addLine(to: CGPoint(x: arenaFrame.maxX - 4, y: thresholdY))
        alertBoundary?.path = linePath

        let overlayRegion = CGRect(
            x: arenaFrame.minX,
            y: thresholdY,
            width: arenaFrame.width,
            height: arenaFrame.maxY - thresholdY
        )
        threatOverlay?.path = UIBezierPath(rect: overlayRegion).cgPath
    }

    /// Determine if blocks have reached overflow
    private func hasReachedOverflow() -> Bool {
        guard !activeBlocks.isEmpty else { return false }
        return peakBlockElevation() >= overflowThreshold
    }

    // MARK: - Session Control

    func beginSession() {
        guard !isArenaActive else { return }

        isArenaActive = true
        hasArenaEnded = false
        isDropHalted = false
        currentPoints = 0
        accumulatedSeconds = 0
        sessionOrigin = Date()
        activeThreat = .calm
        arenaStats = ArenaStatistics()
        eventHandler?.threatStageDidShift(.calm)

        engageChronometer()
        engageBlockDrop()
        if playStyle == .traditional {
            engageOrbDispatch()
        }
        traceEvent("Session started: mode=\(playStyle), difficulty=\(challengeLevel)")
    }

    private func engageOrbDispatch() {
        guard playStyle == .traditional else { return }
        cancelOrbScheduler()
        let initialWait = TimeInterval.random(in: 3...5)
        DispatchQueue.main.asyncAfter(deadline: .now() + initialWait) { [weak self] in
            guard let self = self, self.isArenaActive, !self.hasArenaEnded else { return }
            self.materializeOrb()
            self.scheduleSubsequentOrb()
        }
    }

    private func scheduleSubsequentOrb() {
        guard isArenaActive, !hasArenaEnded else { return }
        let delay = TimeInterval.random(in: 7...12)

        orbScheduler = DispatchSource.makeTimerSource(queue: .main)
        orbScheduler?.schedule(deadline: .now() + delay)
        orbScheduler?.setEventHandler { [weak self] in
            guard let self = self, self.isArenaActive, !self.hasArenaEnded else { return }
            self.materializeOrb()
            self.scheduleSubsequentOrb()
        }
        orbScheduler?.resume()
    }

    private func materializeOrb() {
        guard isArenaActive, !hasArenaEnded else { return }

        let kind = availableBonuses.randomElement() ?? .accelerate
        let diameter: CGFloat = 30
        let leftBound = arenaFrame.minX + diameter / 2 + 10
        let rightBound = arenaFrame.maxX - diameter / 2 - 10
        let xCoord = CGFloat.random(in: leftBound...rightBound)

        let orb = BonusOrb(type: kind, size: diameter)
        orb.powerUpDelegate = self
        orb.position = CGPoint(x: xCoord, y: arenaFrame.maxY - diameter / 2 - 2)
        addChild(orb)
        bonusOrbs.append(orb)

        orb.run(SKAction.sequence([
            SKAction.wait(forDuration: 15),
            SKAction.run { [weak self] in
                self?.discardOrb(orb)
            }
        ]))
    }

    private func discardOrb(_ orb: BonusOrb) {
        if let position = bonusOrbs.firstIndex(where: { $0 === orb }) {
            bonusOrbs.remove(at: position)
        }
        orb.removeFromParent()
    }

    private func engageChronometer() {
        chronometer?.invalidate()
        chronometer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let origin = self.sessionOrigin else { return }
            if self.isArenaActive && !self.hasArenaEnded {
                self.accumulatedSeconds = Date().timeIntervalSince(origin)
                self.eventHandler?.elapsedTimeDidTick(self.accumulatedSeconds)
            }
        }
    }

    func fetchElapsedSeconds() -> TimeInterval {
        return accumulatedSeconds
    }

    func freezeArena() {
        isArenaActive = false
        cancelDropScheduler()
        chronometer?.invalidate()
        chronometer = nil
        cancelOrbScheduler()
        gravityResetWork?.cancel()
        gravityResetWork = nil
        unfreezeWork?.cancel()
        unfreezeWork = nil
        traceEvent("Arena frozen")
    }

    func thawArena() {
        guard !hasArenaEnded else { return }
        isArenaActive = true
        sessionOrigin = Date().addingTimeInterval(-accumulatedSeconds)
        engageChronometer()
        engageBlockDrop()
        if playStyle == .traditional {
            engageOrbDispatch()
        }
        traceEvent("Arena thawed")
    }

    private func engageBlockDrop() {
        cancelDropScheduler()
        guard !isDropHalted else { return }

        dropScheduler = DispatchSource.makeTimerSource(queue: .main)
        dropScheduler?.schedule(deadline: .now() + dropCadence, repeating: dropCadence)
        dropScheduler?.setEventHandler { [weak self] in
            self?.deployBlock()
            self?.accelerateCadence()
        }
        dropScheduler?.resume()
    }

    private func cancelDropScheduler() {
        dropScheduler?.cancel()
        dropScheduler = nil
    }

    private func cancelOrbScheduler() {
        orbScheduler?.cancel()
        orbScheduler = nil
    }

    private func accelerateCadence() {
        if dropCadence > minimumCadence {
            dropCadence -= cadenceDecay
            if !isDropHalted {
                cancelDropScheduler()
                engageBlockDrop()
            }
        }
    }

    // MARK: - Threat Assessment

    private func peakBlockElevation() -> CGFloat {
        guard !activeBlocks.isEmpty else { return 0 }
        return activeBlocks.map { $0.calculateAccumulatedFrame().maxY }.max() ?? 0
    }

    /// Evaluate current threat level based on block height relative to arena
    private func evaluateThreat() {
        let elevation = peakBlockElevation()
        let warningThreshold = arenaFrame.minY + arenaFrame.height * challengeLevel.alertThreshold
        let criticalThreshold = overflowThreshold - blockDimensions.height * 0.35

        // Calculate threat using proportional distance
        let heightRatio = (elevation - arenaFrame.minY) / arenaFrame.height

        let computedStage: ThreatStage
        if hasReachedOverflow() || elevation >= criticalThreshold {
            computedStage = .severe
        } else if heightRatio > challengeLevel.alertThreshold || elevation >= warningThreshold {
            computedStage = .elevated
        } else {
            computedStage = .calm
        }

        if computedStage != activeThreat {
            activeThreat = computedStage
            eventHandler?.threatStageDidShift(computedStage)
            traceEvent("Threat shifted to: \(computedStage)")
        }

        renderThreatVisuals(computedStage)
    }

    private func renderThreatVisuals(_ stage: ThreatStage) {
        switch stage {
        case .calm:
            alertBoundary?.isHidden = true
            threatOverlay?.fillColor = UIColor.systemRed.withAlphaComponent(0)
        case .elevated:
            alertBoundary?.isHidden = false
            alertBoundary?.strokeColor = UIColor.systemOrange.withAlphaComponent(0.7)
            threatOverlay?.fillColor = UIColor.systemOrange.withAlphaComponent(0.08)
            pulseAlertBoundary()
        case .severe:
            alertBoundary?.isHidden = false
            alertBoundary?.strokeColor = UIColor.systemRed.withAlphaComponent(0.95)
            threatOverlay?.fillColor = UIColor.systemRed.withAlphaComponent(0.15)
            pulseAlertBoundary()
        }
    }

    private func pulseAlertBoundary() {
        guard let line = alertBoundary, line.action(forKey: "throb") == nil else { return }
        let throb = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.4, duration: 0.35),
            SKAction.fadeAlpha(to: 1.0, duration: 0.35)
        ]))
        line.run(throb, withKey: "throb")
    }

    // MARK: - Block Generation

    private func selectBlockVariant() -> BlockVariant {
        let dice = Double.random(in: 0...1)
        if dice < challengeLevel.explosiveOdds { return .explosive }
        if dice < challengeLevel.explosiveOdds + challengeLevel.barrierOdds { return .barrier }
        if dice < challengeLevel.explosiveOdds + challengeLevel.barrierOdds + challengeLevel.goldenOdds { return .doubler }
        return .standard
    }

    /// Fabricate a block for classic mode
    private func fabricateClassicBlock() -> MahjongBlock {
        let asset = completeTileCollection.randomElement() ?? tileSetAlpha0
        let variant = selectBlockVariant()
        return MahjongBlock(assetData: asset, dimensions: blockDimensions, variant: variant, playStyle: .traditional)
    }

    /// Fabricate a block for match challenge mode
    private func fabricateMatchBlock() -> MahjongBlock {
        let shouldAlign = Double.random(in: 0...1) < alignmentProbability
        let shownDigit = Int.random(in: 1...9)
        let facePoints: Int
        let asset: MahjongTileAsset

        if shouldAlign {
            facePoints = shownDigit
            asset = MahjongTileAsset.collection(forRank: shownDigit).randomElement()
                ?? completeTileCollection.randomElement()
                ?? tileSetAlpha0
        } else {
            var mismatch = Int.random(in: 1...9)
            while mismatch == shownDigit {
                mismatch = Int.random(in: 1...9)
            }
            facePoints = mismatch
            let filtered = completeTileCollection.filter { $0.faceRank != shownDigit }
            asset = filtered.randomElement() ?? completeTileCollection.randomElement() ?? tileSetAlpha0
        }

        return MahjongBlock(
            assetData: asset,
            dimensions: blockDimensions,
            variant: .standard,
            playStyle: .pairElimination,
            shownDigit: shownDigit,
            facePoints: facePoints
        )
    }

    /// Create appropriate block based on current play style
    private func synthesizeBlock() -> MahjongBlock {
        switch playStyle {
        case .traditional:
            return fabricateClassicBlock()
        case .pairElimination:
            return fabricateMatchBlock()
        }
    }

    private func deployBlock() {
        guard isArenaActive, !hasArenaEnded, !isDropHalted else { return }

        let bounds = blockMovementBounds()
        var entryY = bounds.bottomEdge
        if !activeBlocks.isEmpty {
            entryY = max(bounds.bottomEdge, peakBlockElevation())
        }

        if hasReachedOverflow() {
            concludeSession()
            return
        }

        let fresh = synthesizeBlock()
        fresh.blockReceiver = self

        let entryX = CGFloat.random(in: bounds.leftEdge...bounds.rightEdge)
        fresh.position = CGPoint(x: entryX, y: entryY)
        fresh.physicsBody?.affectedByGravity = false

        fresh.setScale(0)
        fresh.alpha = 0
        addChild(fresh)
        activeBlocks.append(fresh)

        let entrance = SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.4),
                SKAction.fadeIn(withDuration: 0.4)
            ]),
            SKAction.sequence([
                SKAction.scale(to: 1.1, duration: 0.1),
                SKAction.scale(to: 1.0, duration: 0.1)
            ]),
            SKAction.run { fresh.physicsBody?.affectedByGravity = true }
        ])
        fresh.run(entrance)

        // Reset combo if too much time passed since last clear
        let now = CACurrentMediaTime()
        if now - lastClearTimestamp > comboWindowDuration {
            arenaStats.breakCombo()
        }
    }

    /// Remove block from scene with optional scoring
    func dismissBlock(_ block: MahjongBlock, withReward: Bool) {
        guard let idx = activeBlocks.firstIndex(where: { $0 === block }) else { return }
        activeBlocks.remove(at: idx)
        guard withReward else { return }

        var baseReward = block.facePoints * 10
        if block.isDoublerBlock {
            baseReward *= 2
        }

        // Combo scoring
        let now = CACurrentMediaTime()
        if now - lastClearTimestamp <= comboWindowDuration {
            arenaStats.registerClear()
            let comboMultiplier = min(arenaStats.consecutiveClears, 5)
            let comboBonus = baseReward * comboMultiplier / 10
            baseReward += comboBonus
            arenaStats.addBonusPoints(comboBonus)
        } else {
            arenaStats.breakCombo()
            arenaStats.registerClear()
        }
        lastClearTimestamp = now

        currentPoints += baseReward
    }

    /// Detonate explosive block affecting nearby blocks
    private func detonateExplosive(at block: MahjongBlock) {
        let blastRadius = blockDimensions.width * 1.8
        let affected = activeBlocks.filter { other in
            other !== block && hypot(other.position.x - block.position.x, other.position.y - block.position.y) < blastRadius
        }
        for target in affected {
            target.clearBlock()
        }
    }

    /// Sweep the highest layer of blocks
    private func sweepTopLayer() {
        guard !activeBlocks.isEmpty else { return }
        let ceiling = peakBlockElevation()
        let cutoff = ceiling - blockDimensions.height * 0.6
        let upperBlocks = activeBlocks
            .filter { $0.calculateAccumulatedFrame().maxY >= cutoff }
            .sorted { $0.calculateAccumulatedFrame().maxY > $1.calculateAccumulatedFrame().maxY }
            .prefix(3)

        for block in upperBlocks {
            block.clearBlock()
        }
    }

    private func detectOverflow() {
        if hasReachedOverflow() {
            concludeSession()
        }
    }

    private func concludeSession() {
        guard !hasArenaEnded else { return }

        hasArenaEnded = true
        isArenaActive = false
        cancelDropScheduler()
        chronometer?.invalidate()
        chronometer = nil
        cancelOrbScheduler()
        gravityResetWork?.cancel()
        gravityResetWork = nil
        unfreezeWork?.cancel()
        unfreezeWork = nil

        gravityFactor = challengeLevel.weightFactor
        applyGravityVector()
        eventHandler?.threatStageDidShift(.calm)
        eventHandler?.arenaDidConclude(finalPoints: currentPoints)
        traceEvent("Session concluded: points=\(currentPoints), cleared=\(arenaStats.blocksCleared), bestCombo=\(arenaStats.bestCombo)")
    }

    // MARK: - Bonus Effects

    private func engageSuspension(length: TimeInterval = 3.0) {
        isDropHalted = true
        cancelDropScheduler()
        unfreezeWork?.cancel()

        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.isDropHalted = false
            if self.isArenaActive && !self.hasArenaEnded {
                self.engageBlockDrop()
            }
            self.eventHandler?.displayBonusNotice("")
        }
        unfreezeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + length, execute: work)
        traceEvent("Drop suspended for \(length)s")
    }

    private func spinRandomReward() {
        let candidates: [BonusKind] = [.accelerate, .decelerate, .suspend, .sweepTop]
        let selection = candidates.randomElement() ?? .accelerate
        engageBonus(kind: selection, viaRandom: true)
    }

    private func engageBonus(kind: BonusKind, viaRandom: Bool = false) {
        let prefix = viaRandom ? "🎡 Lucky! " : ""

        switch kind {
        case .accelerate:
            gravityFactor = challengeLevel.weightFactor * 1.5
            eventHandler?.displayBonusNotice(prefix + "⚡ Speed Up!")
            scheduleGravityNormalization(after: 5)
        case .decelerate:
            gravityFactor = challengeLevel.weightFactor * 0.5
            eventHandler?.displayBonusNotice(prefix + "🐌 Speed Down!")
            scheduleGravityNormalization(after: 5)
        case .suspend:
            eventHandler?.displayBonusNotice(prefix + "❄️ Freeze!")
            engageSuspension()
        case .sweepTop:
            sweepTopLayer()
            eventHandler?.displayBonusNotice(prefix + "🧹 Clear Top!")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                self?.eventHandler?.displayBonusNotice("")
            }
            return
        case .randomReward:
            spinRandomReward()
            return
        }
        applyGravityVector()
    }

    private func applyGravityVector() {
        let baseVector: CGFloat = -3.0
        physicsWorld.gravity = CGVector(dx: 0, dy: baseVector * gravityFactor)
    }

    private func scheduleGravityNormalization(after delay: TimeInterval) {
        gravityResetWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.gravityFactor = self.challengeLevel.weightFactor
            self.applyGravityVector()
            self.eventHandler?.displayBonusNotice("")
        }
        gravityResetWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // MARK: - Logging

    /// Trace significant gameplay events for diagnostics
    private func traceEvent(_ message: String) {
        #if DEBUG
        let timestamp = String(format: "%.2f", accumulatedSeconds)
        print("[TileArena t=\(timestamp)] \(message)")
        #endif
    }

    override func willMove(from view: SKView) {
        cancelDropScheduler()
        chronometer?.invalidate()
        cancelOrbScheduler()
        gravityResetWork?.cancel()
        unfreezeWork?.cancel()
    }
}

// MARK: - SKPhysicsContactDelegate

extension TileArenaScene: SKPhysicsContactDelegate {
    func didBegin(_ contact: SKPhysicsContact) {}
}

// MARK: - BlockEventReceiver

extension TileArenaScene: BlockEventReceiver {
    func blockWasCleared(_ block: MahjongBlock, cause: BlockClearCause) {
        let shouldReward = cause == .earned
        dismissBlock(block, withReward: shouldReward)
    }

    func explosiveBlockDetonated(_ block: MahjongBlock) {
        detonateExplosive(at: block)
    }
}

// MARK: - BonusOrbNotifier

extension TileArenaScene: BonusOrbNotifier {
    func bonusOrbActivated(kind: BonusKind) {
        arenaStats.orbsCollected += 1
        engageBonus(kind: kind)
    }
}
