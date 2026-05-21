
import UIKit

/// 教程指引控制器 - 以卡片式分段展示游戏规则
class TutorialViewController: UIViewController {

    // MARK: - 界面元素

    private var verticalScroller: UIScrollView!
    private var scrollContent: UIView!
    private var dismissBtn: UIButton!
    private var mainStack: UIStackView!

    // MARK: - 教程数据模型

    private struct TutorialSegment {
        let icon: String
        let heading: String
        let body: String
    }

    private let tutorialSegments: [TutorialSegment] = [
        TutorialSegment(
            icon: "🎮",
            heading: "CLASSIC MODE",
            body: "Tap tiles to eliminate them. Each tile requires taps equal to its value (shown on the tile)."
        ),
        TutorialSegment(
            icon: "🎯",
            heading: "CLASSIC SCORING",
            body: "• Eliminate tiles: value × 10 points\n• Golden tiles: 2× score multiplier"
        ),
        TutorialSegment(
            icon: "⚡",
            heading: "POWER-UP BALLS (Classic only)",
            body: "• Red ball (⚡ Speed Up): Tiles fall 50% faster for 5 seconds\n• Blue ball (🐌 Speed Down): Tiles fall 50% slower for 5 seconds\n• Freeze, Clear Top, and Lucky Wheel also appear randomly"
        ),
        TutorialSegment(
            icon: "🧩",
            heading: "MATCH & CLEAR MODE",
            body: "Some tiles have matching face value and displayed number (green border). Others do not (orange border).\n\n• Tap a matching tile once to score (value × 10)\n• Tap the red × button on a mismatched tile to remove it without scoring\n• Tapping a mismatched tile body does nothing useful — use delete!"
        ),
        TutorialSegment(
            icon: "⚠️",
            heading: "GAME OVER",
            body: "Game ends when tiles fill the grass-bordered pool (stack reaches the pool top edge)."
        ),
        TutorialSegment(
            icon: "💡",
            heading: "TIP",
            body: "In Match & Clear, clear mismatches quickly before the pool fills up!"
        )
    ]

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        composeTutorialLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        animateCardsEntrance()
    }

    // MARK: - 布局搭建

    private func composeTutorialLayout() {
        _ = mountDuneBackdrop(veil: .moderate)

        placeDismissButton()
        placeScrollContainer()
        populateSegmentCards()
    }

    /// 顶部返回按钮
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

    /// 滚动容器
    private func placeScrollContainer() {
        verticalScroller = UIScrollView()
        verticalScroller.showsVerticalScrollIndicator = false
        verticalScroller.alwaysBounceVertical = true
        verticalScroller.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(verticalScroller)

        scrollContent = UIView()
        scrollContent.translatesAutoresizingMaskIntoConstraints = false
        verticalScroller.addSubview(scrollContent)

        NSLayoutConstraint.activate([
            verticalScroller.topAnchor.constraint(equalTo: dismissBtn.bottomAnchor, constant: 12),
            verticalScroller.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            verticalScroller.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            verticalScroller.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            scrollContent.topAnchor.constraint(equalTo: verticalScroller.topAnchor),
            scrollContent.leadingAnchor.constraint(equalTo: verticalScroller.leadingAnchor),
            scrollContent.trailingAnchor.constraint(equalTo: verticalScroller.trailingAnchor),
            scrollContent.bottomAnchor.constraint(equalTo: verticalScroller.bottomAnchor),
            scrollContent.widthAnchor.constraint(equalTo: verticalScroller.widthAnchor)
        ])
    }

    /// 用 UIStackView 组织独立卡片
    private func populateSegmentCards() {
        // 页面标题
        let pageHeading = UILabel()
        pageHeading.text = "How to Play"
        SaharaDuneVisuals.dressSectionLabel(pageHeading, dimension: 28)
        pageHeading.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.addSubview(pageHeading)

        // 创建垂直 StackView 容纳所有分段卡片
        mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 14
        mainStack.alignment = .fill
        mainStack.distribution = .equalSpacing
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        scrollContent.addSubview(mainStack)

        // 为每个教程段落生成卡片
        for (idx, segment) in tutorialSegments.enumerated() {
            let card = buildSegmentCard(segment: segment, index: idx)
            mainStack.addArrangedSubview(card)
        }

        NSLayoutConstraint.activate([
            pageHeading.topAnchor.constraint(equalTo: scrollContent.topAnchor, constant: 8),
            pageHeading.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: 24),
            pageHeading.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -24),

            mainStack.topAnchor.constraint(equalTo: pageHeading.bottomAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: scrollContent.leadingAnchor, constant: 20),
            mainStack.trailingAnchor.constraint(equalTo: scrollContent.trailingAnchor, constant: -20),
            mainStack.bottomAnchor.constraint(equalTo: scrollContent.bottomAnchor, constant: -24)
        ])
    }

    /// 构造单个分段卡片
    private func buildSegmentCard(segment: TutorialSegment, index: Int) -> UIView {
        let wrapper = UIView()
        SaharaDuneVisuals.formatPanel(wrapper, radius: 16)
        wrapper.alpha = 0
        wrapper.transform = CGAffineTransform(translationX: 0, y: 20)
        wrapper.tag = 500 + index

        // 图标标签
        let iconLabel = UILabel()
        iconLabel.text = segment.icon
        iconLabel.font = .systemFont(ofSize: 28)
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        wrapper.addSubview(iconLabel)

        // 段落标题
        let titleLabel = UILabel()
        titleLabel.text = segment.heading
        titleLabel.font = SaharaDuneVisuals.Typography.pillFont(dimension: 17, emphasis: .bold)
        titleLabel.textColor = SaharaDuneVisuals.Palette.mainInk
        titleLabel.numberOfLines = 1
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        wrapper.addSubview(titleLabel)

        // 分隔线
        let separator = UIView()
        separator.backgroundColor = SaharaDuneVisuals.Palette.fadedInk.withAlphaComponent(0.2)
        separator.translatesAutoresizingMaskIntoConstraints = false
        wrapper.addSubview(separator)

        // 正文内容
        let bodyLabel = UILabel()
        bodyLabel.text = segment.body
        SaharaDuneVisuals.dressBodyLabel(bodyLabel, dimension: 15)
        bodyLabel.numberOfLines = 0
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        wrapper.addSubview(bodyLabel)

        NSLayoutConstraint.activate([
            iconLabel.topAnchor.constraint(equalTo: wrapper.topAnchor, constant: 16),
            iconLabel.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 16),
            iconLabel.widthAnchor.constraint(equalToConstant: 36),

            titleLabel.centerYAnchor.constraint(equalTo: iconLabel.centerYAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: iconLabel.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: -16),

            separator.topAnchor.constraint(equalTo: iconLabel.bottomAnchor, constant: 12),
            separator.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 16),
            separator.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: -16),
            separator.heightAnchor.constraint(equalToConstant: 1),

            bodyLabel.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 12),
            bodyLabel.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 16),
            bodyLabel.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: -16),
            bodyLabel.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor, constant: -16)
        ])

        return wrapper
    }

    /// 卡片依次淡入滑上动画
    private func animateCardsEntrance() {
        for (idx, segment) in tutorialSegments.enumerated() {
            let tag = 500 + idx
            guard let card = mainStack?.viewWithTag(tag) ?? view.viewWithTag(tag) else { continue }
            UIView.animate(
                withDuration: 0.4,
                delay: Double(idx) * 0.08,
                usingSpringWithDamping: 0.8,
                initialSpringVelocity: 0.3,
                options: [.curveEaseOut],
                animations: {
                    card.alpha = 1
                    card.transform = .identity
                }
            )
        }
    }

    // MARK: - 交互回调

    @objc private func onDismissTapped() {
        navigationController?.popViewController(animated: true)
    }
}
