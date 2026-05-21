
import UIKit

/// 历史记录与性能统计控制器
class HistoryViewController: UIViewController {

    // MARK: - 界面元素

    private var dismissBtn: UIButton!
    private var screenHeading: UILabel!
    private var metricsContainer: UIView!
    private var metricsLabel: UILabel!
    private var recordList: UITableView!
    private var placeholderView: UIView!
    private var purgeBtn: UIButton!

    /// 统计条形指示器集合
    private var barIndicators: [UIView] = []

    private var entries: [MatchHistoryEntry] = []

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        composeHistoryLayout()
        refreshEntries()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        refreshEntries()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        SaharaDuneVisuals.syncGradientBounds(for: purgeBtn)
    }

    // MARK: - 界面搭建

    private func composeHistoryLayout() {
        _ = mountDuneBackdrop(veil: .moderate)

        placeDismissButton()
        placeScreenHeading()
        placePurgeButton()
        placeMetricsPanel()
        placeRecordList()
        placePlaceholderView()
    }

    /// 返回按钮
    private func placeDismissButton() {
        dismissBtn = UIButton(type: .system)
        dismissBtn.setTitle("← Back", for: .normal)
        SaharaDuneVisuals.formatMinorButton(dismissBtn, dimension: 16)
        dismissBtn.addTarget(self, action: #selector(onDismissTapped), for: .touchUpInside)
        dismissBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(dismissBtn)

        NSLayoutConstraint.activate([
            dismissBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            dismissBtn.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            dismissBtn.widthAnchor.constraint(equalToConstant: 100),
            dismissBtn.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    /// 页面标题
    private func placeScreenHeading() {
        screenHeading = UILabel()
        screenHeading.text = "Game Records"
        SaharaDuneVisuals.dressSectionLabel(screenHeading, dimension: 26)
        screenHeading.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(screenHeading)

        NSLayoutConstraint.activate([
            screenHeading.topAnchor.constraint(equalTo: dismissBtn.bottomAnchor, constant: 18),
            screenHeading.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            screenHeading.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20)
        ])
    }

    /// 全部清除按钮
    private func placePurgeButton() {
        purgeBtn = UIButton(type: .system)
        purgeBtn.setTitle("Delete All", for: .normal)
        purgeBtn.titleLabel?.font = SaharaDuneVisuals.Typography.pillFont(dimension: 14, emphasis: .bold)
        _ = SaharaDuneVisuals.injectGradientLayer(
            into: purgeBtn,
            spectrum: [
                UIColor(red: 0.92, green: 0.32, blue: 0.22, alpha: 1),
                UIColor(red: 0.72, green: 0.18, blue: 0.15, alpha: 1)
            ],
            radius: 18
        )
        purgeBtn.addTarget(self, action: #selector(onPurgeTapped), for: .touchUpInside)
        purgeBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(purgeBtn)

        NSLayoutConstraint.activate([
            purgeBtn.centerYAnchor.constraint(equalTo: dismissBtn.centerYAnchor),
            purgeBtn.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            purgeBtn.widthAnchor.constraint(equalToConstant: 108),
            purgeBtn.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    /// 统计指标面板（带简易条形图展示）
    private func placeMetricsPanel() {
        metricsContainer = UIView()
        SaharaDuneVisuals.formatPanel(metricsContainer, radius: 16)
        metricsContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(metricsContainer)

        metricsLabel = UILabel()
        metricsLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 15, emphasis: .medium)
        metricsLabel.textColor = SaharaDuneVisuals.Palette.subtleInk
        metricsLabel.numberOfLines = 0
        metricsLabel.translatesAutoresizingMaskIntoConstraints = false
        metricsContainer.addSubview(metricsLabel)

        NSLayoutConstraint.activate([
            metricsContainer.topAnchor.constraint(equalTo: screenHeading.bottomAnchor, constant: 16),
            metricsContainer.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            metricsContainer.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),

            metricsLabel.topAnchor.constraint(equalTo: metricsContainer.topAnchor, constant: 14),
            metricsLabel.leadingAnchor.constraint(equalTo: metricsContainer.leadingAnchor, constant: 16),
            metricsLabel.trailingAnchor.constraint(equalTo: metricsContainer.trailingAnchor, constant: -16),
            metricsLabel.bottomAnchor.constraint(equalTo: metricsContainer.bottomAnchor, constant: -14)
        ])
    }

    /// 记录列表
    private func placeRecordList() {
        recordList = UITableView()
        recordList.backgroundColor = .clear
        recordList.separatorStyle = .none
        recordList.delegate = self
        recordList.dataSource = self
        recordList.register(HistoryEntryCell.self, forCellReuseIdentifier: "HistoryEntry")
        recordList.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(recordList)

        NSLayoutConstraint.activate([
            recordList.topAnchor.constraint(equalTo: metricsContainer.bottomAnchor, constant: 16),
            recordList.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            recordList.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            recordList.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])
    }

    /// 空数据占位图示
    private func placePlaceholderView() {
        placeholderView = UIView()
        placeholderView.isHidden = true
        placeholderView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(placeholderView)

        // 空白图标
        let emptyIcon = UILabel()
        emptyIcon.text = "🏆"
        emptyIcon.font = .systemFont(ofSize: 56)
        emptyIcon.textAlignment = .center
        emptyIcon.translatesAutoresizingMaskIntoConstraints = false
        placeholderView.addSubview(emptyIcon)

        // 主提示文案
        let primaryHint = UILabel()
        primaryHint.text = "No Records Yet"
        primaryHint.font = SaharaDuneVisuals.Typography.pillFont(dimension: 22, emphasis: .bold)
        primaryHint.textColor = SaharaDuneVisuals.Palette.mainInk
        primaryHint.textAlignment = .center
        primaryHint.translatesAutoresizingMaskIntoConstraints = false
        placeholderView.addSubview(primaryHint)

        // 副提示文案
        let secondaryHint = UILabel()
        secondaryHint.text = "Play a game to see your scores here!"
        secondaryHint.font = SaharaDuneVisuals.Typography.pillFont(dimension: 16, emphasis: .medium)
        secondaryHint.textColor = SaharaDuneVisuals.Palette.fadedInk
        secondaryHint.textAlignment = .center
        secondaryHint.numberOfLines = 0
        secondaryHint.translatesAutoresizingMaskIntoConstraints = false
        placeholderView.addSubview(secondaryHint)

        NSLayoutConstraint.activate([
            placeholderView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            placeholderView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 30),
            placeholderView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 40),
            placeholderView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -40),

            emptyIcon.topAnchor.constraint(equalTo: placeholderView.topAnchor),
            emptyIcon.centerXAnchor.constraint(equalTo: placeholderView.centerXAnchor),

            primaryHint.topAnchor.constraint(equalTo: emptyIcon.bottomAnchor, constant: 12),
            primaryHint.centerXAnchor.constraint(equalTo: placeholderView.centerXAnchor),

            secondaryHint.topAnchor.constraint(equalTo: primaryHint.bottomAnchor, constant: 8),
            secondaryHint.leadingAnchor.constraint(equalTo: placeholderView.leadingAnchor),
            secondaryHint.trailingAnchor.constraint(equalTo: placeholderView.trailingAnchor),
            secondaryHint.bottomAnchor.constraint(equalTo: placeholderView.bottomAnchor)
        ])
    }

    // MARK: - 数据管理

    private func refreshEntries() {
        entries = MatchArchiveService.shared.retrieveAllEntries()
        rebuildMetricsDisplay()
        recordList.reloadData()
        togglePlaceholderVisibility()
        togglePurgeButtonVisibility()
    }

    /// 刷新统计指标（含简易条形图）
    private func rebuildMetricsDisplay() {
        // 清除旧的条形指示器
        barIndicators.forEach { $0.removeFromSuperview() }
        barIndicators.removeAll()

        let metrics = MatchArchiveService.shared.calculateMetrics()
        if metrics.totalGames == 0 {
            metricsLabel.text = "No games played yet.\nStart playing to see your stats!"
            return
        }

        let avgPts = Int(metrics.averageScore.rounded())
        let longestText = MatchArchiveService.renderElapsedText(metrics.longestDuration)
        let avgTimeText = MatchArchiveService.renderElapsedText(metrics.averageDuration)

        metricsLabel.text = """
        Total Games: \(metrics.totalGames)
        Average Score: \(avgPts)
        Highest Score: \(metrics.highestScore)
        Longest Survival: \(longestText)
        Average Time: \(avgTimeText)
        """

        // 在最近 5 局数据上绘制简易水平条形对比
        guard entries.count >= 2 else { return }
        let recentSlice = Array(entries.prefix(5))
        let topVal = recentSlice.map(\.score).max() ?? 1
        guard topVal > 0 else { return }

        let barHeight: CGFloat = 6
        let barSpacing: CGFloat = 4
        let barAreaTop: CGFloat = 8

        for (idx, record) in recentSlice.enumerated() {
            let ratio = CGFloat(record.score) / CGFloat(topVal)
            let bar = UIView()
            bar.backgroundColor = SaharaDuneVisuals.Palette.accentInk.withAlphaComponent(0.6 + 0.4 * ratio)
            bar.layer.cornerRadius = barHeight / 2
            bar.translatesAutoresizingMaskIntoConstraints = false
            metricsContainer.addSubview(bar)
            barIndicators.append(bar)

            let yOffset = barAreaTop + CGFloat(idx) * (barHeight + barSpacing)
            NSLayoutConstraint.activate([
                bar.trailingAnchor.constraint(equalTo: metricsContainer.trailingAnchor, constant: -16),
                bar.topAnchor.constraint(equalTo: metricsContainer.topAnchor, constant: 14 + yOffset),
                bar.heightAnchor.constraint(equalToConstant: barHeight),
                bar.widthAnchor.constraint(equalTo: metricsContainer.widthAnchor, multiplier: ratio * 0.25)
            ])
        }
    }

    private func togglePlaceholderVisibility() {
        placeholderView.isHidden = !entries.isEmpty
        recordList.isHidden = entries.isEmpty
    }

    private func togglePurgeButtonVisibility() {
        purgeBtn.isHidden = entries.isEmpty
    }

    // MARK: - 交互回调

    @objc private func onDismissTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func onPurgeTapped() {
        let confirmation = UIAlertController(
            title: "Delete All Records",
            message: "Are you sure you want to delete all game records? This action cannot be undone.",
            preferredStyle: .alert
        )

        confirmation.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        confirmation.addAction(UIAlertAction(title: "Delete All", style: .destructive) { [weak self] _ in
            MatchArchiveService.shared.purgeAllEntries()
            self?.refreshEntries()
        })

        present(confirmation, animated: true)
    }
}

// MARK: - UITableViewDataSource

extension HistoryViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return entries.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "HistoryEntry", for: indexPath) as! HistoryEntryCell
        let entry = entries[indexPath.row]
        cell.populate(from: entry, position: indexPath.row + 1)
        return cell
    }
}

// MARK: - UITableViewDelegate

extension HistoryViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 100
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let target = entries[indexPath.row]
        MatchArchiveService.shared.removeEntry(id: target.id)
        refreshEntries()
    }

    func tableView(_ tableView: UITableView, titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        return "Delete"
    }
}

// MARK: - HistoryEntryCell 单条记录展示单元

class HistoryEntryCell: UITableViewCell {

    private var panelView: UIView!
    private var positionLabel: UILabel!
    private var pointsLabel: UILabel!
    private var infoLabel: UILabel!
    private var timestampLabel: UILabel!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        buildCellLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildCellLayout() {
        backgroundColor = .clear
        selectionStyle = .none

        panelView = UIView()
        SaharaDuneVisuals.formatPanel(panelView, radius: 14)
        panelView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(panelView)

        positionLabel = UILabel()
        positionLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 22, emphasis: .heavy)
        positionLabel.textColor = SaharaDuneVisuals.Palette.accentInk
        positionLabel.textAlignment = .center
        positionLabel.translatesAutoresizingMaskIntoConstraints = false
        panelView.addSubview(positionLabel)

        pointsLabel = UILabel()
        pointsLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 20, emphasis: .bold)
        pointsLabel.textColor = SaharaDuneVisuals.Palette.mainInk
        pointsLabel.textAlignment = .left
        pointsLabel.translatesAutoresizingMaskIntoConstraints = false
        panelView.addSubview(pointsLabel)

        infoLabel = UILabel()
        infoLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 13, emphasis: .medium)
        infoLabel.textColor = SaharaDuneVisuals.Palette.subtleInk
        infoLabel.textAlignment = .left
        infoLabel.translatesAutoresizingMaskIntoConstraints = false
        panelView.addSubview(infoLabel)

        timestampLabel = UILabel()
        timestampLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 12, emphasis: .regular)
        timestampLabel.textColor = SaharaDuneVisuals.Palette.fadedInk
        timestampLabel.textAlignment = .left
        timestampLabel.translatesAutoresizingMaskIntoConstraints = false
        panelView.addSubview(timestampLabel)

        NSLayoutConstraint.activate([
            panelView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            panelView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            panelView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            panelView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),

            positionLabel.leadingAnchor.constraint(equalTo: panelView.leadingAnchor, constant: 14),
            positionLabel.centerYAnchor.constraint(equalTo: panelView.centerYAnchor),
            positionLabel.widthAnchor.constraint(equalToConstant: 44),

            pointsLabel.leadingAnchor.constraint(equalTo: positionLabel.trailingAnchor, constant: 12),
            pointsLabel.topAnchor.constraint(equalTo: panelView.topAnchor, constant: 14),
            pointsLabel.trailingAnchor.constraint(equalTo: panelView.trailingAnchor, constant: -14),

            infoLabel.leadingAnchor.constraint(equalTo: pointsLabel.leadingAnchor),
            infoLabel.topAnchor.constraint(equalTo: pointsLabel.bottomAnchor, constant: 2),
            infoLabel.trailingAnchor.constraint(equalTo: panelView.trailingAnchor, constant: -14),

            timestampLabel.leadingAnchor.constraint(equalTo: pointsLabel.leadingAnchor),
            timestampLabel.topAnchor.constraint(equalTo: infoLabel.bottomAnchor, constant: 4),
            timestampLabel.trailingAnchor.constraint(equalTo: panelView.trailingAnchor, constant: -14)
        ])
    }

    func populate(from entry: MatchHistoryEntry, position: Int) {
        positionLabel.text = "#\(position)"

        switch position {
        case 1:
            positionLabel.textColor = SaharaDuneVisuals.Palette.accentInk
        case 2:
            positionLabel.textColor = SaharaDuneVisuals.Palette.subtleInk
        case 3:
            positionLabel.textColor = SaharaDuneVisuals.Palette.historyGradientA
        default:
            positionLabel.textColor = SaharaDuneVisuals.Palette.fadedInk
        }

        pointsLabel.text = "Score: \(entry.score)"
        infoLabel.text = "Time: \(MatchArchiveService.renderElapsedText(entry.duration)) · \(entry.difficulty.title)"

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        timestampLabel.text = dateFormatter.string(from: entry.date)
    }
}
