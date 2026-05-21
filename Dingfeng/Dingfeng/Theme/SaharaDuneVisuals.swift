
import UIKit

// MARK: - 深夜靛蓝视觉体系

enum SaharaDuneVisuals {

    // MARK: - 配色面板

    struct Palette {
        private init() {}

        // 背景色阶（深色系）
        static let zenithBlue    = UIColor(red: 0.06, green: 0.08, blue: 0.18, alpha: 1.0)
        static let horizonWarm   = UIColor(red: 0.08, green: 0.10, blue: 0.22, alpha: 1.0)
        static let dunePale      = UIColor(red: 0.10, green: 0.13, blue: 0.28, alpha: 1.0)
        static let duneRich      = UIColor(red: 0.12, green: 0.15, blue: 0.32, alpha: 1.0)
        static let twilightBrown = UIColor(red: 0.05, green: 0.06, blue: 0.14, alpha: 1.0)

        // 文字色
        static let mainInk       = UIColor(red: 0.94, green: 0.96, blue: 1.0, alpha: 1.0)
        static let subtleInk     = UIColor(red: 0.72, green: 0.78, blue: 0.92, alpha: 0.92)
        static let accentInk     = UIColor(red: 0.30, green: 0.88, blue: 0.78, alpha: 1.0)
        static let fadedInk      = UIColor(red: 0.55, green: 0.60, blue: 0.75, alpha: 0.72)

        // 投影与卡片填充
        static let deepShadow    = UIColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 1.0)
        static let panelFill     = UIColor(red: 0.12, green: 0.14, blue: 0.25, alpha: 0.65)
        static let panelStroke   = UIColor(red: 0.30, green: 0.88, blue: 0.78, alpha: 0.30)

        // 按钮梯度组
        static let actionGradientA  = UIColor(red: 0.22, green: 0.72, blue: 0.95, alpha: 1.0)
        static let actionGradientB  = UIColor(red: 0.12, green: 0.42, blue: 0.85, alpha: 1.0)
        static let tutorialGradientA = UIColor(red: 0.30, green: 0.85, blue: 0.65, alpha: 1.0)
        static let tutorialGradientB = UIColor(red: 0.15, green: 0.55, blue: 0.50, alpha: 1.0)
        static let historyGradientA = UIColor(red: 0.65, green: 0.45, blue: 0.95, alpha: 1.0)
        static let historyGradientB = UIColor(red: 0.40, green: 0.25, blue: 0.75, alpha: 1.0)
        static let haltGradientA    = UIColor(red: 0.85, green: 0.55, blue: 0.22, alpha: 0.95)
        static let haltGradientB    = UIColor(red: 0.65, green: 0.35, blue: 0.15, alpha: 0.95)
        static let continueGradientA = UIColor(red: 0.30, green: 0.85, blue: 0.55, alpha: 0.95)
        static let continueGradientB = UIColor(red: 0.15, green: 0.60, blue: 0.40, alpha: 0.95)
    }

    // MARK: - 排版规格

    struct Typography {
        private init() {}

        static func pillFont(dimension: CGFloat, emphasis: UIFont.Weight) -> UIFont {
            let raw = UIFont.systemFont(ofSize: dimension, weight: emphasis)
            guard let rounded = raw.fontDescriptor.withDesign(.rounded) else { return raw }
            return UIFont(descriptor: rounded, size: dimension)
        }
    }

    // MARK: - 标签装饰

    static func dressHeroLabel(_ target: UILabel) {
        target.font = Typography.pillFont(dimension: 36, emphasis: .heavy)
        target.textColor = Palette.mainInk
        target.textAlignment = .center
        let shadowLayer = target.layer
        shadowLayer.shadowColor = Palette.accentInk.cgColor
        shadowLayer.shadowOffset = .init(width: 0, height: 0)
        shadowLayer.shadowOpacity = 0.45
        shadowLayer.shadowRadius = 12
    }

    static func dressSectionLabel(_ target: UILabel, dimension: CGFloat = 22) {
        target.font = Typography.pillFont(dimension: dimension, emphasis: .bold)
        target.textColor = Palette.mainInk
        target.textAlignment = .center
        target.layer.shadowColor = Palette.accentInk.cgColor
        target.layer.shadowOffset = .init(width: 0, height: 0)
        target.layer.shadowOpacity = 0.3
        target.layer.shadowRadius = 6
    }

    static func dressBodyLabel(_ target: UILabel, dimension: CGFloat = 17) {
        target.font = Typography.pillFont(dimension: dimension, emphasis: .medium)
        target.textColor = Palette.subtleInk
    }

    static func dressHighlightLabel(_ target: UILabel, dimension: CGFloat = 20) {
        target.font = Typography.pillFont(dimension: dimension, emphasis: .bold)
        target.textColor = Palette.accentInk
        target.layer.shadowColor = Palette.accentInk.cgColor
        target.layer.shadowOffset = .init(width: 0, height: 0)
        target.layer.shadowOpacity = 0.5
        target.layer.shadowRadius = 6
    }

    static func dressHUDLabel(_ target: UILabel, dimension: CGFloat = 16) {
        target.font = Typography.pillFont(dimension: dimension, emphasis: .bold)
        target.textColor = Palette.mainInk
        target.textAlignment = .center
        target.layer.shadowColor = Palette.deepShadow.cgColor
        target.layer.shadowOffset = .init(width: 0, height: 1)
        target.layer.shadowOpacity = 0.4
        target.layer.shadowRadius = 2
    }

    // MARK: - 面板与控件外观

    static func formatPanel(_ target: UIView, radius: CGFloat = 16) {
        target.backgroundColor = Palette.panelFill
        target.layer.cornerRadius = radius
        target.layer.borderWidth = 1
        target.layer.borderColor = Palette.panelStroke.cgColor
        target.layer.shadowColor = Palette.deepShadow.cgColor
        target.layer.shadowOffset = .init(width: 0, height: 6)
        target.layer.shadowOpacity = 0.4
        target.layer.shadowRadius = 12
        if #available(iOS 13.0, *) {
            target.layer.cornerCurve = .continuous
        }
    }

    @discardableResult
    static func injectGradientLayer(into btn: UIButton, spectrum: [UIColor], radius: CGFloat) -> CAGradientLayer {
        let grad = CAGradientLayer()
        grad.colors = spectrum.map(\.cgColor)
        grad.startPoint = .init(x: 0, y: 0)
        grad.endPoint = .init(x: 1, y: 1)
        grad.cornerRadius = radius
        grad.frame = btn.bounds
        btn.layer.insertSublayer(grad, at: 0)
        btn.layer.cornerRadius = radius
        if #available(iOS 13.0, *) {
            btn.layer.cornerCurve = .continuous
        }
        btn.layer.borderWidth = 1
        btn.layer.borderColor = UIColor.white.withAlphaComponent(0.15).cgColor
        btn.layer.shadowColor = Palette.deepShadow.cgColor
        btn.layer.shadowOffset = .init(width: 0, height: 4)
        btn.layer.shadowOpacity = 0.5
        btn.layer.shadowRadius = 12
        btn.setTitleColor(Palette.mainInk, for: .normal)
        btn.titleLabel?.font = Typography.pillFont(dimension: 20, emphasis: .bold)
        return grad
    }

    static func syncGradientBounds(for btn: UIButton) {
        guard let subs = btn.layer.sublayers else { return }
        for sub in subs where sub is CAGradientLayer {
            sub.frame = btn.bounds
        }
    }

    static func formatMinorButton(_ btn: UIButton, dimension: CGFloat = 15) {
        btn.titleLabel?.font = Typography.pillFont(dimension: dimension, emphasis: .semibold)
        btn.setTitleColor(Palette.mainInk, for: .normal)
        btn.backgroundColor = UIColor(red: 0.14, green: 0.16, blue: 0.28, alpha: 0.75)
        btn.layer.cornerRadius = 18
        if #available(iOS 13.0, *) {
            btn.layer.cornerCurve = .continuous
        }
        btn.layer.borderWidth = 1
        btn.layer.borderColor = Palette.panelStroke.cgColor
    }

    static func formatSelector(_ seg: UISegmentedControl) {
        seg.backgroundColor = UIColor(red: 0.08, green: 0.10, blue: 0.20, alpha: 0.8)
        seg.selectedSegmentTintColor = UIColor(red: 0.20, green: 0.65, blue: 0.85, alpha: 1.0)
        let idle: [NSAttributedString.Key: Any] = [
            .foregroundColor: Palette.fadedInk,
            .font: Typography.pillFont(dimension: 14, emphasis: .semibold)
        ]
        let active: [NSAttributedString.Key: Any] = [
            .foregroundColor: Palette.mainInk,
            .font: Typography.pillFont(dimension: 14, emphasis: .bold)
        ]
        seg.setTitleTextAttributes(idle, for: .normal)
        seg.setTitleTextAttributes(active, for: .selected)
    }

    // MARK: - 统计徽章

    static func formatStatsBadge(_ target: UIView) {
        target.backgroundColor = UIColor(red: 0.08, green: 0.10, blue: 0.20, alpha: 0.7)
        target.layer.cornerRadius = 12
        target.layer.borderWidth = 1
        target.layer.borderColor = Palette.accentInk.withAlphaComponent(0.4).cgColor
        target.layer.shadowColor = Palette.accentInk.cgColor
        target.layer.shadowOffset = .init(width: 0, height: 0)
        target.layer.shadowOpacity = 0.2
        target.layer.shadowRadius = 8
        target.clipsToBounds = false
    }
}

// MARK: - 面纱强度

enum DuneVeilStrength {
    case transparent
    case subtle
    case moderate
}

// MARK: - 深空渐变画布

final class DuneGradientCanvas: UIView {

    private let skyGradient = CAGradientLayer()
    private let solarHalo = CAGradientLayer()
    private let breezeEmitter = CAEmitterLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        assembleLayers()
        configureBreezeParticles()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        assembleLayers()
        configureBreezeParticles()
    }

    private func assembleLayers() {
        skyGradient.colors = [
            SaharaDuneVisuals.Palette.zenithBlue.cgColor,
            SaharaDuneVisuals.Palette.horizonWarm.cgColor,
            SaharaDuneVisuals.Palette.dunePale.cgColor,
            SaharaDuneVisuals.Palette.duneRich.cgColor,
            SaharaDuneVisuals.Palette.twilightBrown.cgColor
        ]
        skyGradient.locations = [0.0, 0.25, 0.50, 0.75, 1.0]
        skyGradient.startPoint = .init(x: 0.5, y: 0.0)
        skyGradient.endPoint = .init(x: 0.5, y: 1.0)
        layer.insertSublayer(skyGradient, at: 0)

        solarHalo.type = .radial
        solarHalo.colors = [
            UIColor(red: 0.20, green: 0.50, blue: 0.95, alpha: 0.18).cgColor,
            UIColor(red: 0.15, green: 0.35, blue: 0.80, alpha: 0.0).cgColor
        ]
        solarHalo.startPoint = .init(x: 0.5, y: 0.5)
        solarHalo.endPoint = .init(x: 1.0, y: 1.0)
        layer.insertSublayer(solarHalo, above: skyGradient)
    }

    private func configureBreezeParticles() {
        let cell = CAEmitterCell()
        cell.birthRate = 4
        cell.lifetime = 12.0
        cell.velocity = 10
        cell.velocityRange = 5
        cell.emissionLongitude = .pi
        cell.emissionRange = .pi / 4
        cell.scale = 0.02
        cell.scaleRange = 0.015
        cell.alphaSpeed = -0.05
        cell.color = UIColor(red: 0.30, green: 0.88, blue: 0.78, alpha: 0.15).cgColor

        breezeEmitter.emitterCells = [cell]
        breezeEmitter.emitterShape = .line
        breezeEmitter.renderMode = .additive
        layer.addSublayer(breezeEmitter)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        skyGradient.frame = bounds

        let haloSpan = min(bounds.width, bounds.height) * 1.2
        solarHalo.frame = CGRect(
            x: bounds.midX - haloSpan * 0.5,
            y: bounds.height * 0.2,
            width: haloSpan,
            height: haloSpan
        )

        breezeEmitter.emitterPosition = CGPoint(x: bounds.midX, y: 0)
        breezeEmitter.emitterSize = CGSize(width: bounds.width, height: 1)
        breezeEmitter.frame = bounds
    }
}

// MARK: - 控制器扩展

extension UIViewController {

    @discardableResult
    func mountDuneBackdrop(veil: DuneVeilStrength = .subtle) -> (canvas: DuneGradientCanvas, veilLayer: UIView?) {
        let canvas = DuneGradientCanvas(frame: view.bounds)
        canvas.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(canvas, at: 0)

        NSLayoutConstraint.activate([
            canvas.topAnchor.constraint(equalTo: view.topAnchor),
            canvas.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            canvas.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            canvas.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        var veilView: UIView?
        if veil != .transparent {
            let sheet = UIView()
            sheet.isUserInteractionEnabled = false
            sheet.translatesAutoresizingMaskIntoConstraints = false
            switch veil {
            case .subtle:
                sheet.backgroundColor = UIColor(red: 0.05, green: 0.06, blue: 0.12, alpha: 0.25)
            case .moderate:
                sheet.backgroundColor = UIColor(red: 0.03, green: 0.04, blue: 0.10, alpha: 0.45)
            case .transparent:
                break
            }
            view.insertSubview(sheet, aboveSubview: canvas)
            NSLayoutConstraint.activate([
                sheet.topAnchor.constraint(equalTo: view.topAnchor),
                sheet.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                sheet.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                sheet.bottomAnchor.constraint(equalTo: view.bottomAnchor)
            ])
            veilView = sheet
        }

        view.backgroundColor = SaharaDuneVisuals.Palette.twilightBrown
        return (canvas, veilView)
    }
}

// MARK: - HUD 胶囊

final class SandHUDPill: UIView {

    let titleLabel = UILabel()

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        SaharaDuneVisuals.formatPanel(self, radius: 14)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - 动效集

enum SaharaAnimations {

    static func applyShimmer(to target: UIView, duration: CFTimeInterval = 2.0) {
        let shimmer = CAGradientLayer()
        shimmer.colors = [
            UIColor.clear.cgColor,
            UIColor.white.withAlphaComponent(0.08).cgColor,
            UIColor.clear.cgColor
        ]
        shimmer.locations = [0.0, 0.5, 1.0]
        shimmer.startPoint = .init(x: 0, y: 0.5)
        shimmer.endPoint = .init(x: 1, y: 0.5)
        shimmer.frame = target.bounds
        shimmer.name = "sahara_shimmer"
        target.layer.addSublayer(shimmer)

        let shift = CABasicAnimation(keyPath: "locations")
        shift.fromValue = [-1.0, -0.5, 0.0]
        shift.toValue = [1.0, 1.5, 2.0]
        shift.duration = duration
        shift.repeatCount = .infinity
        shimmer.add(shift, forKey: "shimmer_slide")
    }

    static func applySandDrift(to target: UIView, displacement: CGFloat = 6, cycleDuration: CFTimeInterval = 3.5) {
        let drift = CAKeyframeAnimation(keyPath: "transform.translation.x")
        drift.values = [0, displacement, -displacement * 0.4, displacement * 0.6, 0]
        drift.keyTimes = [0, 0.25, 0.5, 0.75, 1.0]
        drift.duration = cycleDuration
        drift.repeatCount = .infinity
        drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        target.layer.add(drift, forKey: "sahara_sand_drift")
    }

    static func applyHeatWave(to target: UIView, intensity: CGFloat = 1.5, speed: CFTimeInterval = 0.12) {
        let wobble = CAKeyframeAnimation(keyPath: "transform.translation.y")
        wobble.values = [0, intensity, -intensity, intensity * 0.5, 0]
        wobble.keyTimes = [0, 0.2, 0.5, 0.8, 1.0]
        wobble.duration = speed * 5
        wobble.repeatCount = .infinity
        target.layer.add(wobble, forKey: "sahara_heat_wave")
    }

    static func purgeAnimations(from target: UIView) {
        target.layer.removeAnimation(forKey: "sahara_sand_drift")
        target.layer.removeAnimation(forKey: "sahara_heat_wave")
        if let shimmer = target.layer.sublayers?.first(where: { $0.name == "sahara_shimmer" }) {
            shimmer.removeFromSuperlayer()
        }
    }
}

// MARK: - 粒子覆盖层

final class SandStormOverlay: UIView {

    private let stormEmitter = CAEmitterLayer()
    private var stormIntensity: Float = 1.0

    init(intensity: Float = 1.0) {
        self.stormIntensity = intensity
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        buildStormSystem()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        buildStormSystem()
    }

    private func buildStormSystem() {
        let coarseGrain = CAEmitterCell()
        coarseGrain.birthRate = 12 * stormIntensity
        coarseGrain.lifetime = 6.0
        coarseGrain.velocity = 60
        coarseGrain.velocityRange = 25
        coarseGrain.emissionLongitude = .pi / 2
        coarseGrain.emissionRange = .pi / 6
        coarseGrain.scale = 0.03
        coarseGrain.scaleRange = 0.015
        coarseGrain.alphaRange = 0.2
        coarseGrain.alphaSpeed = -0.08
        coarseGrain.color = UIColor(red: 0.30, green: 0.88, blue: 0.78, alpha: 0.25).cgColor

        let fineGrain = CAEmitterCell()
        fineGrain.birthRate = 20 * stormIntensity
        fineGrain.lifetime = 8.0
        fineGrain.velocity = 35
        fineGrain.velocityRange = 15
        fineGrain.emissionLongitude = .pi / 2
        fineGrain.emissionRange = .pi / 4
        fineGrain.scale = 0.015
        fineGrain.scaleRange = 0.008
        fineGrain.alphaRange = 0.15
        fineGrain.alphaSpeed = -0.05
        fineGrain.color = UIColor(red: 0.22, green: 0.65, blue: 0.90, alpha: 0.18).cgColor

        stormEmitter.emitterCells = [coarseGrain, fineGrain]
        stormEmitter.emitterShape = .line
        stormEmitter.renderMode = .oldestFirst
        layer.addSublayer(stormEmitter)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        stormEmitter.emitterPosition = CGPoint(x: bounds.midX, y: -10)
        stormEmitter.emitterSize = CGSize(width: bounds.width, height: 1)
        stormEmitter.frame = bounds
    }

    func adjustIntensity(_ newLevel: Float) {
        stormIntensity = max(0, min(newLevel, 3.0))
        stormEmitter.emitterCells?.forEach { cell in
            cell.birthRate = cell.birthRate / stormIntensity * newLevel
        }
    }

    func fadeOut(duration: TimeInterval = 1.5, completion: (() -> Void)? = nil) {
        UIView.animate(withDuration: duration, animations: {
            self.alpha = 0
        }, completion: { _ in
            self.stormEmitter.birthRate = 0
            completion?()
        })
    }
}
