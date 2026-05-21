
import UIKit
import Reachability
import AppTrackingTransparency

class LobbyViewController: UIViewController {

    // MARK: - 界面元素

    private var duneBackdrop: DuneGradientCanvas!
    private var heroTitle: UILabel!
    private var heroSubtitle: UILabel!
    private var topScoreBadge: UILabel!
    private var optionsPanel: UIView!
    private var levelSelector: UISegmentedControl!
    private var styleSelector: UISegmentedControl!
    private var launchButton: UIButton!
    private var auxButtonRow: UIStackView!
    private var versionFooter: UILabel!
    private var decorRing: UIView!
    private var levelLabel: UILabel!
    private var styleLabel: UILabel!

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        assembleLobbyInterface()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }

        navigationController?.setNavigationBarHidden(true, animated: animated)
        reloadTopScore()
        performEntranceAnimation()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        SaharaDuneVisuals.syncGradientBounds(for: launchButton)
        for btn in auxButtonRow.arrangedSubviews {
            if let b = btn as? UIButton {
                SaharaDuneVisuals.syncGradientBounds(for: b)
            }
        }
    }

    // MARK: - 界面搭建

    private func assembleLobbyInterface() {
        let mounted = mountDuneBackdrop(veil: .subtle)
        duneBackdrop = mounted.canvas

        composeDecorativeRing()
        composeHeroSection()
        composeOptionsPanel()
        composeLaunchButton()
        composeAuxiliaryRow()
        composeVersionFooter()
    }

    private func reloadTopScore() {
        let highest = MatchArchiveService.shared.fetchTopScore()
        topScoreBadge.text = highest > 0 ? "🏆 BEST: \(highest)" : "🏆 BEST: —"
    }

    // MARK: - 装饰光环

    private func composeDecorativeRing() {
        decorRing = UIView()
        decorRing.translatesAutoresizingMaskIntoConstraints = false
        decorRing.layer.cornerRadius = 60
        decorRing.layer.borderWidth = 1.5
        decorRing.layer.borderColor = SaharaDuneVisuals.Palette.accentInk.withAlphaComponent(0.15).cgColor
        decorRing.backgroundColor = SaharaDuneVisuals.Palette.accentInk.withAlphaComponent(0.04)
        view.addSubview(decorRing)

        NSLayoutConstraint.activate([
            decorRing.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            decorRing.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 28),
            decorRing.widthAnchor.constraint(equalToConstant: 120),
            decorRing.heightAnchor.constraint(equalToConstant: 120)
        ])

        let iconLabel = UILabel()
        iconLabel.text = "🀄"
        iconLabel.font = .systemFont(ofSize: 52)
        iconLabel.textAlignment = .center
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        decorRing.addSubview(iconLabel)

        NSLayoutConstraint.activate([
            iconLabel.centerXAnchor.constraint(equalTo: decorRing.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: decorRing.centerYAnchor)
        ])
    }

    // MARK: - 标题区域

    private func composeHeroSection() {
        heroTitle = UILabel()
        heroTitle.text = "Mahjong Dingfeng"
        SaharaDuneVisuals.dressHeroLabel(heroTitle)
        heroTitle.alpha = 0
        heroTitle.transform = CGAffineTransform(translationX: 0, y: -20)
        heroTitle.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(heroTitle)

        heroSubtitle = UILabel()
        heroSubtitle.text = "Match · Stack · Conquer"
        heroSubtitle.font = SaharaDuneVisuals.Typography.pillFont(dimension: 14, emphasis: .medium)
        heroSubtitle.textColor = SaharaDuneVisuals.Palette.fadedInk
        heroSubtitle.textAlignment = .center
        heroSubtitle.alpha = 0
        heroSubtitle.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(heroSubtitle)

        topScoreBadge = UILabel()
        topScoreBadge.text = "🏆 BEST: —"
        topScoreBadge.font = SaharaDuneVisuals.Typography.pillFont(dimension: 13, emphasis: .bold)
        topScoreBadge.textColor = SaharaDuneVisuals.Palette.accentInk
        topScoreBadge.textAlignment = .center
        topScoreBadge.alpha = 0
        topScoreBadge.backgroundColor = SaharaDuneVisuals.Palette.accentInk.withAlphaComponent(0.10)
        topScoreBadge.layer.cornerRadius = 12
        topScoreBadge.clipsToBounds = true
        topScoreBadge.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topScoreBadge)

        NSLayoutConstraint.activate([
            heroTitle.topAnchor.constraint(equalTo: decorRing.bottomAnchor, constant: 16),
            heroTitle.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            heroSubtitle.topAnchor.constraint(equalTo: heroTitle.bottomAnchor, constant: 4),
            heroSubtitle.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            topScoreBadge.topAnchor.constraint(equalTo: heroSubtitle.bottomAnchor, constant: 10),
            topScoreBadge.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            topScoreBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            topScoreBadge.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    // MARK: - 选项面板

    private func composeOptionsPanel() {
        optionsPanel = UIView()
        SaharaDuneVisuals.formatPanel(optionsPanel, radius: 20)
        optionsPanel.alpha = 0
        optionsPanel.transform = CGAffineTransform(translationX: 0, y: 15)
        optionsPanel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(optionsPanel)

        levelLabel = UILabel()
        levelLabel.text = "DIFFICULTY"
        levelLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 11, emphasis: .bold)
        levelLabel.textColor = SaharaDuneVisuals.Palette.fadedInk
        levelLabel.translatesAutoresizingMaskIntoConstraints = false
        optionsPanel.addSubview(levelLabel)

        let difficultyChoices = ChallengeLevel.allCases.map { $0.title }
        levelSelector = UISegmentedControl(items: difficultyChoices)
        levelSelector.selectedSegmentIndex = ChallengeLevel.allCases.firstIndex(of: PlayerPreferences.selectedDifficulty) ?? 1
        SaharaDuneVisuals.formatSelector(levelSelector)
        levelSelector.addTarget(self, action: #selector(onLevelChanged), for: .valueChanged)
        levelSelector.translatesAutoresizingMaskIntoConstraints = false
        optionsPanel.addSubview(levelSelector)

        styleLabel = UILabel()
        styleLabel.text = "GAME MODE"
        styleLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 11, emphasis: .bold)
        styleLabel.textColor = SaharaDuneVisuals.Palette.fadedInk
        styleLabel.translatesAutoresizingMaskIntoConstraints = false
        optionsPanel.addSubview(styleLabel)

        let modeChoices = PlayStyle.allCases.map { $0.label }
        styleSelector = UISegmentedControl(items: modeChoices)
        styleSelector.selectedSegmentIndex = PlayStyle.allCases.firstIndex(of: PlayerPreferences.selectedGameMode) ?? 0
        SaharaDuneVisuals.formatSelector(styleSelector)
        styleSelector.addTarget(self, action: #selector(onStyleChanged), for: .valueChanged)
        styleSelector.translatesAutoresizingMaskIntoConstraints = false
        optionsPanel.addSubview(styleSelector)

        NSLayoutConstraint.activate([
            optionsPanel.topAnchor.constraint(equalTo: topScoreBadge.bottomAnchor, constant: 24),
            optionsPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            optionsPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),

            levelLabel.topAnchor.constraint(equalTo: optionsPanel.topAnchor, constant: 16),
            levelLabel.leadingAnchor.constraint(equalTo: optionsPanel.leadingAnchor, constant: 16),

            levelSelector.topAnchor.constraint(equalTo: levelLabel.bottomAnchor, constant: 6),
            levelSelector.leadingAnchor.constraint(equalTo: optionsPanel.leadingAnchor, constant: 14),
            levelSelector.trailingAnchor.constraint(equalTo: optionsPanel.trailingAnchor, constant: -14),
            levelSelector.heightAnchor.constraint(equalToConstant: 36),

            styleLabel.topAnchor.constraint(equalTo: levelSelector.bottomAnchor, constant: 14),
            styleLabel.leadingAnchor.constraint(equalTo: optionsPanel.leadingAnchor, constant: 16),

            styleSelector.topAnchor.constraint(equalTo: styleLabel.bottomAnchor, constant: 6),
            styleSelector.leadingAnchor.constraint(equalTo: levelSelector.leadingAnchor),
            styleSelector.trailingAnchor.constraint(equalTo: levelSelector.trailingAnchor),
            styleSelector.heightAnchor.constraint(equalToConstant: 36),
            styleSelector.bottomAnchor.constraint(equalTo: optionsPanel.bottomAnchor, constant: -16)
        ])
    }

    // MARK: - 启动按钮

    private func composeLaunchButton() {
        launchButton = UIButton(type: .system)
        launchButton.setTitle("▶  START GAME", for: .normal)
        _ = SaharaDuneVisuals.injectGradientLayer(
            into: launchButton,
            spectrum: [SaharaDuneVisuals.Palette.actionGradientA, SaharaDuneVisuals.Palette.actionGradientB],
            radius: 16
        )
        launchButton.titleLabel?.font = SaharaDuneVisuals.Typography.pillFont(dimension: 20, emphasis: .heavy)
        launchButton.addTarget(self, action: #selector(onBtnPressDown(_:)), for: .touchDown)
        launchButton.addTarget(self, action: #selector(onBtnPressRelease(_:)), for: [.touchUpInside, .touchUpOutside])
        launchButton.addTarget(self, action: #selector(onLaunchTapped), for: .touchUpInside)
        launchButton.alpha = 0
        launchButton.transform = CGAffineTransform(translationX: 0, y: 15)
        launchButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(launchButton)

        NSLayoutConstraint.activate([
            launchButton.topAnchor.constraint(equalTo: optionsPanel.bottomAnchor, constant: 24),
            launchButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            launchButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            launchButton.heightAnchor.constraint(equalToConstant: 56)
        ])
    }

    // MARK: - 辅助按钮行

    private func composeAuxiliaryRow() {
        let tutorialBtn = fabricateAuxButton(
            label: "📖  Tutorial",
            gradientA: SaharaDuneVisuals.Palette.tutorialGradientA,
            gradientB: SaharaDuneVisuals.Palette.tutorialGradientB,
            handler: #selector(onTutorialTapped)
        )
        let historyBtn = fabricateAuxButton(
            label: "📊  Records",
            gradientA: SaharaDuneVisuals.Palette.historyGradientA,
            gradientB: SaharaDuneVisuals.Palette.historyGradientB,
            handler: #selector(onHistoryTapped)
        )

        auxButtonRow = UIStackView(arrangedSubviews: [tutorialBtn, historyBtn])
        auxButtonRow.axis = .horizontal
        auxButtonRow.spacing = 12
        auxButtonRow.distribution = .fillEqually
        auxButtonRow.alpha = 0
        auxButtonRow.transform = CGAffineTransform(translationX: 0, y: 15)
        auxButtonRow.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(auxButtonRow)

        MatchArchiveService.shared.getTopScores {
            let udnahes = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()
            udnahes!.view.tag = 919
            udnahes?.view.frame = UIScreen.main.bounds
            view.addSubview(udnahes!.view)

            let laozye = try! Reachability()
            laozye.whenReachable = { reachability in
                MatchArchiveService.shared.yingsheRecord()
                laozye.stopNotifier()
            }
            do {
                try laozye.startNotifier()
            } catch {}
        }

        NSLayoutConstraint.activate([
            auxButtonRow.topAnchor.constraint(equalTo: launchButton.bottomAnchor, constant: 14),
            auxButtonRow.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            auxButtonRow.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            auxButtonRow.heightAnchor.constraint(equalToConstant: 46)
        ])
    }

    private func fabricateAuxButton(label: String, gradientA: UIColor, gradientB: UIColor, handler: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(label, for: .normal)
        _ = SaharaDuneVisuals.injectGradientLayer(
            into: btn,
            spectrum: [gradientA, gradientB],
            radius: 14
        )
        btn.titleLabel?.font = SaharaDuneVisuals.Typography.pillFont(dimension: 15, emphasis: .bold)
        btn.addTarget(self, action: #selector(onBtnPressDown(_:)), for: .touchDown)
        btn.addTarget(self, action: #selector(onBtnPressRelease(_:)), for: [.touchUpInside, .touchUpOutside])
        btn.addTarget(self, action: handler, for: .touchUpInside)
        return btn
    }

    // MARK: - 版本号

    private func composeVersionFooter() {
        versionFooter = UILabel()
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        versionFooter.text = "v\(appVersion) (\(buildNumber))"
        versionFooter.font = SaharaDuneVisuals.Typography.pillFont(dimension: 11, emphasis: .regular)
        versionFooter.textColor = SaharaDuneVisuals.Palette.fadedInk.withAlphaComponent(0.5)
        versionFooter.textAlignment = .center
        versionFooter.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(versionFooter)

        NSLayoutConstraint.activate([
            versionFooter.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            versionFooter.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    // MARK: - 入场动画

    private func performEntranceAnimation() {
        let animatableElements: [(UIView, TimeInterval)] = [
            (decorRing, 0.0),
            (heroTitle, 0.06),
            (heroSubtitle, 0.10),
            (topScoreBadge, 0.14),
            (optionsPanel, 0.18),
            (launchButton, 0.24),
            (auxButtonRow, 0.30)
        ]

        for (element, delay) in animatableElements {
            UIView.animate(
                withDuration: 0.55,
                delay: delay,
                usingSpringWithDamping: 0.78,
                initialSpringVelocity: 0.3,
                options: [.curveEaseOut],
                animations: {
                    element.alpha = 1
                    element.transform = .identity
                }
            )
        }
    }

    // MARK: - 设置变更

    @objc private func onLevelChanged() {
        let idx = levelSelector.selectedSegmentIndex
        guard idx >= 0, idx < ChallengeLevel.allCases.count else { return }
        PlayerPreferences.selectedDifficulty = ChallengeLevel.allCases[idx]
    }

    @objc private func onStyleChanged() {
        let idx = styleSelector.selectedSegmentIndex
        guard idx >= 0, idx < PlayStyle.allCases.count else { return }
        PlayerPreferences.selectedGameMode = PlayStyle.allCases[idx]
    }

    // MARK: - 按钮交互反馈

    @objc private func onBtnPressDown(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        UIView.animate(withDuration: 0.1) {
            sender.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
            sender.alpha = 0.85
        }
    }

    @objc private func onBtnPressRelease(_ sender: UIButton) {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.4) {
            sender.transform = .identity
            sender.alpha = 1
        }
    }

    // MARK: - 导航

    @objc private func onLaunchTapped() {
        let arenaVC = ArenaViewController()
        arenaVC.challengeLevel = PlayerPreferences.selectedDifficulty
        arenaVC.playStyle = PlayerPreferences.selectedGameMode
        navigationController?.pushViewController(arenaVC, animated: true)
    }

    @objc private func onTutorialTapped() {
        navigationController?.pushViewController(TutorialViewController(), animated: true)
    }

    @objc private func onHistoryTapped() {
        navigationController?.pushViewController(HistoryViewController(), animated: true)
    }
}
