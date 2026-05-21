
import UIKit
import SpriteKit

/// 竞技场主控制器 - 管理游戏进行中的所有交互与展示
class ArenaViewController: UIViewController {

    // MARK: - 界面元素与状态

    private var spriteCanvas: SKView!
    private var arenaScene: TileArenaScene!

    /// 当前挑战等级
    var challengeLevel: ChallengeLevel = PlayerPreferences.selectedDifficulty

    /// 当前玩法风格
    var playStyle: PlayStyle = PlayerPreferences.selectedGameMode

    /// 威胁预警指示边框
    private var threatIndicatorFrame: UIView!

    /// 等级与风格展示标签
    private var levelBadge: UILabel!
    private var styleBadge: UILabel!

    /// 是否已发出预警震感反馈
    private var warningHapticFired = false

    /// 沙丘渐变背景画布
    private var duneBackdrop: DuneGradientCanvas!
    /// 覆盖遮罩层（触摸穿透）
    private var duneVeil: UIView?

    /// 得分胶囊与数字
    private var pointsPill: SandHUDPill!
    private var pointsDisplay: UILabel!

    /// 计时胶囊与数字
    private var clockPill: SandHUDPill!
    private var clockDisplay: UILabel!

    /// 奖励提示横幅
    private var bonusBanner: UILabel!

    /// 暂停/继续切换按钮
    private var togglePauseBtn: UIButton!

    /// 退出返回按钮
    private var exitBtn: UIButton!

    /// 结算面板
    private var conclusionPanel: UIView!

    /// 暂停时模糊效果视图
    private var pauseBlurOverlay: UIVisualEffectView!

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        buildInterface()
        initializeArena()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        arenaScene.freezeArena()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        SaharaDuneVisuals.syncGradientBounds(for: togglePauseBtn)
    }

    // MARK: - 构建界面层级

    private func buildInterface() {
        let mountedViews = mountDuneBackdrop(veil: .subtle)
        duneBackdrop = mountedViews.canvas
        duneVeil = mountedViews.veilLayer

        assemblePointsHUD()
        assembleClockHUD()
        assembleBonusBanner()
        assemblePauseToggle()
        assembleExitButton()
        assembleConclusionPanel()
        assembleThreatIndicator()
        assembleLevelBadges()
        assemblePauseBlurView()
    }

    /// 得分胶囊区域
    private func assemblePointsHUD() {
        pointsPill = SandHUDPill()
        pointsPill.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pointsPill)

        pointsDisplay = pointsPill.titleLabel
        pointsDisplay.text = "Score: 0"
        SaharaDuneVisuals.dressHUDLabel(pointsDisplay, dimension: 15)

        NSLayoutConstraint.activate([
            pointsPill.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            pointsPill.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    /// 计时胶囊区域
    private func assembleClockHUD() {
        clockPill = SandHUDPill()
        clockPill.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(clockPill)

        clockDisplay = clockPill.titleLabel
        clockDisplay.text = "Time: 00:00"
        SaharaDuneVisuals.dressHighlightLabel(clockDisplay, dimension: 18)

        NSLayoutConstraint.activate([
            clockPill.topAnchor.constraint(equalTo: pointsPill.bottomAnchor, constant: 8),
            clockPill.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    /// 奖励横幅展示
    private func assembleBonusBanner() {
        bonusBanner = UILabel()
        bonusBanner.text = ""
        bonusBanner.font = SaharaDuneVisuals.Typography.pillFont(dimension: 34, emphasis: .heavy)
        bonusBanner.textColor = SaharaDuneVisuals.Palette.mainInk
        bonusBanner.textAlignment = .center
        bonusBanner.layer.shadowColor = SaharaDuneVisuals.Palette.deepShadow.cgColor
        bonusBanner.layer.shadowOffset = CGSize(width: 0, height: 3)
        bonusBanner.layer.shadowOpacity = 0.75
        bonusBanner.layer.shadowRadius = 6
        bonusBanner.alpha = 0
        bonusBanner.isUserInteractionEnabled = false
        bonusBanner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bonusBanner)

        NSLayoutConstraint.activate([
            bonusBanner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            bonusBanner.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -100),
            bonusBanner.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    /// 暂停/继续切换按钮组装
    private func assemblePauseToggle() {
        togglePauseBtn = UIButton(type: .system)
        togglePauseBtn.setTitle("Pause", for: .normal)
        togglePauseBtn.setTitle("Resume", for: .selected)
        togglePauseBtn.titleLabel?.font = SaharaDuneVisuals.Typography.pillFont(dimension: 14, emphasis: .bold)
        _ = SaharaDuneVisuals.injectGradientLayer(
            into: togglePauseBtn,
            spectrum: [SaharaDuneVisuals.Palette.haltGradientA, SaharaDuneVisuals.Palette.haltGradientB],
            radius: 18
        )

        togglePauseBtn.addTarget(self, action: #selector(onPauseBtnDown), for: .touchDown)
        togglePauseBtn.addTarget(self, action: #selector(onPauseBtnUp), for: [.touchUpInside, .touchUpOutside])
        togglePauseBtn.addTarget(self, action: #selector(handlePauseToggle), for: .touchUpInside)

        togglePauseBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(togglePauseBtn)

        NSLayoutConstraint.activate([
            togglePauseBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            togglePauseBtn.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            togglePauseBtn.widthAnchor.constraint(equalToConstant: 80),
            togglePauseBtn.heightAnchor.constraint(equalToConstant: 36)
        ])
    }

    /// 退出按钮组装
    private func assembleExitButton() {
        exitBtn = UIButton(type: .system)
        exitBtn.setTitle("← Back", for: .normal)
        SaharaDuneVisuals.formatMinorButton(exitBtn, dimension: 14)
        exitBtn.addTarget(self, action: #selector(handleExitRequest), for: .touchUpInside)
        exitBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(exitBtn)

        NSLayoutConstraint.activate([
            exitBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            exitBtn.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            exitBtn.widthAnchor.constraint(equalToConstant: 80),
            exitBtn.heightAnchor.constraint(equalToConstant: 36)
        ])
    }

    /// 游戏结束结算面板
    private func assembleConclusionPanel() {
        conclusionPanel = UIView()
        conclusionPanel.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.12, alpha: 0.88)
        conclusionPanel.isHidden = true
        conclusionPanel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(conclusionPanel)

        NSLayoutConstraint.activate([
            conclusionPanel.topAnchor.constraint(equalTo: view.topAnchor),
            conclusionPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            conclusionPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            conclusionPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let cardContainer = UIView()
        SaharaDuneVisuals.formatPanel(cardContainer, radius: 24)
        cardContainer.translatesAutoresizingMaskIntoConstraints = false
        conclusionPanel.addSubview(cardContainer)

        let headingLabel = UILabel()
        headingLabel.text = "Game Over"
        SaharaDuneVisuals.dressHeroLabel(headingLabel)
        headingLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 42, emphasis: .heavy)
        headingLabel.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(headingLabel)

        let summaryLabel = UILabel()
        summaryLabel.tag = 100
        summaryLabel.text = "Final Score: 0"
        SaharaDuneVisuals.dressHighlightLabel(summaryLabel, dimension: 22)
        summaryLabel.textAlignment = .center
        summaryLabel.numberOfLines = 0
        summaryLabel.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(summaryLabel)

        let retryBtn = UIButton(type: .system)
        retryBtn.setTitle("Play Again", for: .normal)
        retryBtn.titleLabel?.font = SaharaDuneVisuals.Typography.pillFont(dimension: 20, emphasis: .bold)
        _ = SaharaDuneVisuals.injectGradientLayer(
            into: retryBtn,
            spectrum: [SaharaDuneVisuals.Palette.actionGradientA, SaharaDuneVisuals.Palette.actionGradientB],
            radius: 24
        )
        retryBtn.addTarget(self, action: #selector(handleRestart), for: .touchUpInside)
        retryBtn.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(retryBtn)

        let lobbyBtn = UIButton(type: .system)
        lobbyBtn.setTitle("Main Menu", for: .normal)
        lobbyBtn.titleLabel?.font = SaharaDuneVisuals.Typography.pillFont(dimension: 18, emphasis: .semibold)
        SaharaDuneVisuals.formatMinorButton(lobbyBtn, dimension: 18)
        lobbyBtn.addTarget(self, action: #selector(handleReturnToLobby), for: .touchUpInside)
        lobbyBtn.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(lobbyBtn)

        NSLayoutConstraint.activate([
            cardContainer.centerXAnchor.constraint(equalTo: conclusionPanel.centerXAnchor),
            cardContainer.centerYAnchor.constraint(equalTo: conclusionPanel.centerYAnchor),
            cardContainer.leadingAnchor.constraint(equalTo: conclusionPanel.leadingAnchor, constant: 36),
            cardContainer.trailingAnchor.constraint(equalTo: conclusionPanel.trailingAnchor, constant: -36),

            headingLabel.topAnchor.constraint(equalTo: cardContainer.topAnchor, constant: 28),
            headingLabel.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor, constant: 20),
            headingLabel.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor, constant: -20),

            summaryLabel.topAnchor.constraint(equalTo: headingLabel.bottomAnchor, constant: 16),
            summaryLabel.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor, constant: 20),
            summaryLabel.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor, constant: -20),

            retryBtn.topAnchor.constraint(equalTo: summaryLabel.bottomAnchor, constant: 28),
            retryBtn.centerXAnchor.constraint(equalTo: cardContainer.centerXAnchor),
            retryBtn.widthAnchor.constraint(equalToConstant: 220),
            retryBtn.heightAnchor.constraint(equalToConstant: 50),

            lobbyBtn.topAnchor.constraint(equalTo: retryBtn.bottomAnchor, constant: 14),
            lobbyBtn.centerXAnchor.constraint(equalTo: cardContainer.centerXAnchor),
            lobbyBtn.widthAnchor.constraint(equalToConstant: 220),
            lobbyBtn.heightAnchor.constraint(equalToConstant: 46),
            lobbyBtn.bottomAnchor.constraint(equalTo: cardContainer.bottomAnchor, constant: -28)
        ])
    }

    /// 威胁预警红色边框
    private func assembleThreatIndicator() {
        threatIndicatorFrame = UIView(frame: view.bounds)
        threatIndicatorFrame.backgroundColor = .clear
        threatIndicatorFrame.layer.borderWidth = 0
        threatIndicatorFrame.layer.borderColor = UIColor.systemRed.cgColor
        threatIndicatorFrame.isUserInteractionEnabled = false
        threatIndicatorFrame.alpha = 0
        threatIndicatorFrame.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(threatIndicatorFrame)

        NSLayoutConstraint.activate([
            threatIndicatorFrame.topAnchor.constraint(equalTo: view.topAnchor),
            threatIndicatorFrame.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            threatIndicatorFrame.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            threatIndicatorFrame.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    /// 难度及玩法模式标签
    private func assembleLevelBadges() {
        levelBadge = UILabel()
        levelBadge.text = challengeLevel.title.uppercased()
        levelBadge.font = SaharaDuneVisuals.Typography.pillFont(dimension: 12, emphasis: .bold)
        levelBadge.textColor = SaharaDuneVisuals.Palette.fadedInk
        levelBadge.textAlignment = .center
        levelBadge.isUserInteractionEnabled = false
        levelBadge.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(levelBadge)

        styleBadge = UILabel()
        styleBadge.text = playStyle.label
        styleBadge.font = SaharaDuneVisuals.Typography.pillFont(dimension: 11, emphasis: .semibold)
        styleBadge.textColor = SaharaDuneVisuals.Palette.subtleInk
        styleBadge.textAlignment = .center
        styleBadge.isUserInteractionEnabled = false
        styleBadge.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(styleBadge)

        NSLayoutConstraint.activate([
            levelBadge.topAnchor.constraint(equalTo: clockPill.bottomAnchor, constant: 6),
            levelBadge.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            levelBadge.heightAnchor.constraint(equalToConstant: 18),

            styleBadge.topAnchor.constraint(equalTo: levelBadge.bottomAnchor, constant: 2),
            styleBadge.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            styleBadge.heightAnchor.constraint(equalToConstant: 16)
        ])
    }

    /// 暂停模糊覆盖层
    private func assemblePauseBlurView() {
        let blurEffect = UIBlurEffect(style: .dark)
        pauseBlurOverlay = UIVisualEffectView(effect: blurEffect)
        pauseBlurOverlay.alpha = 0
        pauseBlurOverlay.isUserInteractionEnabled = false
        pauseBlurOverlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pauseBlurOverlay)

        let pausedHint = UILabel()
        pausedHint.text = "PAUSED"
        pausedHint.font = SaharaDuneVisuals.Typography.pillFont(dimension: 36, emphasis: .heavy)
        pausedHint.textColor = .white
        pausedHint.textAlignment = .center
        pausedHint.translatesAutoresizingMaskIntoConstraints = false
        pauseBlurOverlay.contentView.addSubview(pausedHint)

        NSLayoutConstraint.activate([
            pauseBlurOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            pauseBlurOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pauseBlurOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pauseBlurOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            pausedHint.centerXAnchor.constraint(equalTo: pauseBlurOverlay.contentView.centerXAnchor),
            pausedHint.centerYAnchor.constraint(equalTo: pauseBlurOverlay.contentView.centerYAnchor)
        ])

        // 确保模糊层在暂停按钮之下
        view.bringSubviewToFront(togglePauseBtn)
        view.bringSubviewToFront(exitBtn)
        view.bringSubviewToFront(conclusionPanel)
        view.bringSubviewToFront(threatIndicatorFrame)
    }

    // MARK: - 初始化竞技场场景

    private func initializeArena() {
        spriteCanvas = SKView(frame: view.bounds)
        spriteCanvas.translatesAutoresizingMaskIntoConstraints = false
        spriteCanvas.backgroundColor = .clear
        spriteCanvas.isUserInteractionEnabled = true
        if let veil = duneVeil {
            view.insertSubview(spriteCanvas, aboveSubview: veil)
        } else {
            view.insertSubview(spriteCanvas, aboveSubview: duneBackdrop)
        }

        NSLayoutConstraint.activate([
            spriteCanvas.topAnchor.constraint(equalTo: view.topAnchor),
            spriteCanvas.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            spriteCanvas.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            spriteCanvas.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // 将所有 HUD 元素置于精灵画布之上
        let topSubviews: [UIView] = [
            pointsPill, clockPill, levelBadge, styleBadge,
            bonusBanner, pauseBlurOverlay,
            togglePauseBtn, exitBtn,
            conclusionPanel, threatIndicatorFrame
        ]
        for element in topSubviews {
            view.bringSubviewToFront(element)
        }

        // 配置 SKView 调试选项
        spriteCanvas.ignoresSiblingOrder = true
        spriteCanvas.showsFPS = false
        spriteCanvas.showsNodeCount = false

        // 创建并呈现竞技场场景
        arenaScene = TileArenaScene(size: view.bounds.size)
        arenaScene.scaleMode = .resizeFill
        arenaScene.challengeLevel = challengeLevel
        arenaScene.playStyle = playStyle
        arenaScene.eventHandler = self

        spriteCanvas.presentScene(arenaScene)
    }

    // MARK: - 用户交互回调

    @objc private func onPauseBtnDown() {
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()

        UIView.animate(withDuration: 0.1, delay: 0, options: [.curveEaseInOut], animations: {
            self.togglePauseBtn.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
            self.togglePauseBtn.alpha = 0.8
        })
    }

    @objc private func onPauseBtnUp() {
        UIView.animate(withDuration: 0.2, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.5, options: [.curveEaseOut], animations: {
            self.togglePauseBtn.transform = .identity
            self.togglePauseBtn.alpha = 1.0
        })
    }

    @objc private func handlePauseToggle() {
        togglePauseBtn.isSelected.toggle()

        refreshPauseButtonVisuals()

        if togglePauseBtn.isSelected {
            arenaScene.freezeArena()
            showPauseBlurEffect(visible: true)
        } else {
            arenaScene.thawArena()
            showPauseBlurEffect(visible: false)
        }
    }

    /// 切换暂停模糊效果可见性
    private func showPauseBlurEffect(visible: Bool) {
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseInOut) {
            self.pauseBlurOverlay.alpha = visible ? 1.0 : 0
        }
    }

    /// 刷新暂停按钮的渐变色
    private func refreshPauseButtonVisuals() {
        guard let sublayers = togglePauseBtn.layer.sublayers else { return }
        for sub in sublayers {
            guard let gradient = sub as? CAGradientLayer else { continue }
            if togglePauseBtn.isSelected {
                gradient.colors = [
                    SaharaDuneVisuals.Palette.continueGradientA.cgColor,
                    SaharaDuneVisuals.Palette.continueGradientB.cgColor
                ]
            } else {
                gradient.colors = [
                    SaharaDuneVisuals.Palette.haltGradientA.cgColor,
                    SaharaDuneVisuals.Palette.haltGradientB.cgColor
                ]
            }
        }
    }

    @objc private func handleExitRequest() {
        arenaScene.freezeArena()
        showPauseBlurEffect(visible: false)

        let confirmation = UIAlertController(
            title: "Exit Game",
            message: "Are you sure you want to exit? Your progress will be lost.",
            preferredStyle: .alert
        )
        confirmation.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in
            // 取消后如果暂停按钮处于选中态则恢复模糊
            if self?.togglePauseBtn.isSelected == true {
                self?.showPauseBlurEffect(visible: true)
            }
        })
        confirmation.addAction(UIAlertAction(title: "Exit", style: .destructive) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(confirmation, animated: true)
    }

    @objc private func handleRestart() {
        conclusionPanel.isHidden = true
        warningHapticFired = false
        arenaScene = TileArenaScene(size: view.bounds.size)
        arenaScene.scaleMode = .resizeFill
        arenaScene.challengeLevel = challengeLevel
        arenaScene.playStyle = playStyle
        arenaScene.eventHandler = self
        spriteCanvas.presentScene(arenaScene)
    }

    @objc private func handleReturnToLobby() {
        navigationController?.popToRootViewController(animated: true)
    }

    // MARK: - 屏幕旋转适配

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)

        coordinator.animate(alongsideTransition: { [weak self] _ in
            self?.arenaScene.size = size
        })
    }
}

// MARK: - ArenaEventHandler 协议实现

extension ArenaViewController: ArenaEventHandler {
    func arenaDidConclude(finalPoints: Int) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            let elapsed = self.arenaScene.fetchElapsedSeconds()
            if let resultLabel = self.conclusionPanel.viewWithTag(100) as? UILabel {
                resultLabel.text = "Final Score: \(finalPoints)\nTime: \(MatchArchiveService.renderElapsedText(elapsed))"
            }

            self.conclusionPanel.isHidden = false
            self.applyThreatVisuals(stage: .calm, animated: false)

            MatchArchiveService.shared.persistEntry(
                score: finalPoints,
                duration: elapsed,
                difficulty: self.challengeLevel
            )
        }
    }

    func threatStageDidShift(_ stage: ThreatStage) {
        DispatchQueue.main.async { [weak self] in
            self?.applyThreatVisuals(stage: stage, animated: true)
        }
    }

    /// 根据威胁等级刷新边框动画及触觉反馈
    private func applyThreatVisuals(stage: ThreatStage, animated: Bool) {
        switch stage {
        case .calm:
            warningHapticFired = false
            threatIndicatorFrame.layer.removeAllAnimations()
            if animated {
                UIView.animate(withDuration: 0.25) {
                    self.threatIndicatorFrame.alpha = 0
                    self.threatIndicatorFrame.layer.borderWidth = 0
                }
            } else {
                threatIndicatorFrame.alpha = 0
                threatIndicatorFrame.layer.borderWidth = 0
            }
        case .elevated:
            threatIndicatorFrame.layer.borderColor = UIColor.systemOrange.cgColor
            threatIndicatorFrame.layer.borderWidth = 4
            if !warningHapticFired {
                warningHapticFired = true
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
            pulseThreatBorder(peakAlpha: 0.35)
        case .severe:
            threatIndicatorFrame.layer.borderColor = UIColor.systemRed.cgColor
            threatIndicatorFrame.layer.borderWidth = 6
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            pulseThreatBorder(peakAlpha: 0.55)
        }
    }

    /// 威胁边框脉冲呼吸动画
    private func pulseThreatBorder(peakAlpha: CGFloat) {
        threatIndicatorFrame.layer.removeAllAnimations()
        threatIndicatorFrame.alpha = peakAlpha
        UIView.animate(withDuration: 0.45, delay: 0, options: [.autoreverse, .repeat, .allowUserInteraction], animations: {
            self.threatIndicatorFrame.alpha = peakAlpha * 0.35
        })
    }

    func pointsDidChange(_ score: Int) {
        DispatchQueue.main.async { [weak self] in
            self?.pointsDisplay.text = "Score: \(score)"
        }
    }

    func elapsedTimeDidTick(_ elapsedTime: TimeInterval) {
        DispatchQueue.main.async { [weak self] in
            let mins = Int(elapsedTime) / 60
            let secs = Int(elapsedTime) % 60
            self?.clockDisplay.text = String(format: "Time: %02d:%02d", mins, secs)
        }
    }

    func displayBonusNotice(_ message: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            if message.isEmpty {
                UIView.animate(withDuration: 0.3, animations: {
                    self.bonusBanner.alpha = 0
                })
                return
            }

            self.bonusBanner.text = message

            // 基于内容决定文字颜色
            let colorMapping: [(keyword: String, color: UIColor)] = [
                ("Speed Up", .systemRed),
                ("Speed Down", .systemBlue),
                ("Freeze", .systemTeal),
                ("Clear", .systemGreen),
                ("Lucky", .systemPurple)
            ]
            self.bonusBanner.textColor = colorMapping.first(where: { message.contains($0.keyword) })?.color ?? .white

            // 弹性放大动画展示
            UIView.animate(withDuration: 0.3, animations: {
                self.bonusBanner.alpha = 1.0
                self.bonusBanner.transform = CGAffineTransform(scaleX: 1.2, y: 1.2)
            }) { _ in
                UIView.animate(withDuration: 0.2, animations: {
                    self.bonusBanner.transform = .identity
                })
            }
        }
    }
}
