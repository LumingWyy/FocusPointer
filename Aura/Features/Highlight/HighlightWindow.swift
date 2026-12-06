import Cocoa
import QuartzCore

/// 高亮效果覆盖窗口
/// 采用纯 Core Animation (CAGradientLayer + CAShapeLayer) GPU 离屏合成引擎：
/// - 闲置时 0% CPU、0 字节帧缓冲占用
/// - 拖拽与驻留期间由 macOS WindowServer 原生 60/120Hz ProMotion 驱动旋转渐变
/// - 代数令牌 (animationGeneration) 消除快速连击时的淡出竞态抖动
final class HighlightWindow: NSWindow {
    // MARK: - Properties

    /// 当前设置
    private var settings: HighlightSettings

    /// 边框基础尺寸（用于闪现定位预览）
    private var borderSize: CGFloat {
        settings.effectiveHaloDiameter
    }

    /// 拖拽起点（全局屏幕坐标）
    private var dragStart: CGPoint?

    /// 当前鼠标拖拽中是否已超过智能模式切换阈值
    private var hasExceededDragThreshold = false

    /// 智能模式从光环切换为框选矩形的像素阈值
    private let smartDragThreshold: CGFloat = 8.0

    /// 当前覆盖窗口对应的屏幕区域
    private var activeCanvasFrame: CGRect = .zero

    /// 动画代数令牌，防止上一次淡出回调误关新一次点击窗口
    private var animationGeneration: UInt64 = 0

    /// 高性能 Core Animation 画布视图
    private let canvasView: HighlightCanvasView

    // MARK: - Window Capabilities

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    // MARK: - Initialization

    init(settings: HighlightSettings = .default) {
        self.settings = settings
        self.canvasView = HighlightCanvasView(settings: settings)

        super.init(
            contentRect: .zero,
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )

        setupWindow()
    }

    // MARK: - Setup

    private func setupWindow() {
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .screenSaver
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
        ignoresMouseEvents = true
        animationBehavior = .none
        isReleasedWhenClosed = false

        canvasView.frame = .zero
        canvasView.autoresizingMask = [.width, .height]
        contentView = canvasView
    }

    // MARK: - Settings Synchronization

    /// 实时应用新设置
    func updateSettings(_ settings: HighlightSettings) {
        self.settings = settings
        canvasView.updateSettings(settings)
    }

    // MARK: - Public Presentation API

    /// 开始点击或拖拽高亮（鼠标按下）
    func beginDrag(at start: CGPoint) {
        animationGeneration &+= 1
        dragStart = start
        hasExceededDragThreshold = false

        let targetScreen = screen(containing: start) ?? NSScreen.main
        prepareWindowCanvas(for: targetScreen)

        canvasView.activateAnimations()
        updateDrag(to: start)

        if settings.showClickRipple && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let localPoint = CGPoint(
                x: start.x - activeCanvasFrame.minX,
                y: start.y - activeCanvasFrame.minY
            )
            canvasView.triggerClickRipple(
                at: localPoint,
                diameter: settings.effectiveHaloDiameter
            )
        }

        presentWindowSmoothly()
    }

    /// 鼠标移动/拖拽更新（零隐式动画延迟）
    func updateDrag(to current: CGPoint) {
        guard let start = dragStart else { return }

        // 若跨显示器拖拽，动态扩展画布以无缝覆盖多屏
        if !activeCanvasFrame.contains(current), let currentScreen = screen(containing: current) {
            let expanded = activeCanvasFrame.union(currentScreen.frame)
            if expanded != activeCanvasFrame {
                activeCanvasFrame = expanded
                setFrame(expanded, display: false)
                canvasView.updateBackingScale(bestScaleFactor(for: expanded))
            }
        }

        let startLocal = CGPoint(
            x: start.x - activeCanvasFrame.minX,
            y: start.y - activeCanvasFrame.minY
        )
        let currentLocal = CGPoint(
            x: current.x - activeCanvasFrame.minX,
            y: current.y - activeCanvasFrame.minY
        )

        let distance = hypot(currentLocal.x - startLocal.x, currentLocal.y - startLocal.y)
        if distance >= smartDragThreshold {
            hasExceededDragThreshold = true
        }

        let shapeSpec = computeShapeSpec(start: startLocal, current: currentLocal)
        canvasView.renderShape(shapeSpec)
    }

    /// 平滑淡出隐藏高亮并在完成后释放 GPU 资源
    func hide(completion: (() -> Void)? = nil) {
        let generation = animationGeneration
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let fadeDuration = reduceMotion ? 0.08 : settings.fadeSpeed.duration

        NSAnimationContext.runAnimationGroup(
            { context in
                context.duration = fadeDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                self.animator().alphaValue = 0.0
            },
            completionHandler: { [weak self] in
                guard let self = self else {
                    completion?()
                    return
                }
                // 仅当期间没有发生新的点击时才回收窗口资源
                guard self.animationGeneration == generation else {
                    completion?()
                    return
                }
                self.orderOut(nil)
                self.dragStart = nil
                self.hasExceededDragThreshold = false
                self.activeCanvasFrame = .zero
                self.canvasView.deactivateAndReleaseResources()
                self.setFrame(.zero, display: false)
                completion?()
            }
        )
    }

    /// 更新位置（兼容旧接口）
    func updatePosition(_ location: CGPoint) {
        updateDrag(to: location)
    }

    /// 在指定位置闪现一次聚光光环（用于定位光标与调试预览）
    func show(at location: CGPoint) {
        animationGeneration &+= 1
        dragStart = nil
        hasExceededDragThreshold = false

        let targetScreen = screen(containing: location) ?? NSScreen.main
        prepareWindowCanvas(for: targetScreen)

        let size = borderSize
        let localCenter = CGPoint(
            x: location.x - activeCanvasFrame.minX,
            y: location.y - activeCanvasFrame.minY
        )
        let rect = CGRect(
            x: localCenter.x - size / 2,
            y: localCenter.y - size / 2,
            width: size,
            height: size
        )

        canvasView.activateAnimations()
        canvasView.renderShape(.circle(rect: rect))

        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            canvasView.triggerClickRipple(at: localCenter, diameter: size * 1.15)
        }

        presentWindowSmoothly()
    }

    // MARK: - Private Geometry & Presentation Helpers

    private func prepareWindowCanvas(for screen: NSScreen?) {
        let targetFrame = screen?.frame ?? NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        if activeCanvasFrame != targetFrame {
            activeCanvasFrame = targetFrame
            setFrame(targetFrame, display: false)
        }
        let scale = screen?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        canvasView.updateBackingScale(scale)
    }

    private func presentWindowSmoothly() {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if !isVisible || alphaValue < 0.05 {
            alphaValue = 0.0
            orderFrontRegardless()
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = reduceMotion ? 0.04 : 0.11
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            self.animator().alphaValue = 1.0
        }
    }

    private func computeShapeSpec(start: CGPoint, current: CGPoint) -> HighlightShapeSpec {
        let haloDiameter = settings.effectiveHaloDiameter

        switch settings.highlightMode {
        case .halo:
            let rect = CGRect(
                x: current.x - haloDiameter / 2,
                y: current.y - haloDiameter / 2,
                width: haloDiameter,
                height: haloDiameter
            )
            return .circle(rect: rect)

        case .frame:
            return makeRoundedRectSpec(start: start, current: current, minDimension: 28)

        case .smart:
            if !hasExceededDragThreshold {
                let rect = CGRect(
                    x: current.x - haloDiameter / 2,
                    y: current.y - haloDiameter / 2,
                    width: haloDiameter,
                    height: haloDiameter
                )
                return .circle(rect: rect)
            } else {
                return makeRoundedRectSpec(start: start, current: current, minDimension: 22)
            }
        }
    }

    private func makeRoundedRectSpec(start: CGPoint, current: CGPoint, minDimension: CGFloat) -> HighlightShapeSpec {
        let rawWidth = abs(current.x - start.x)
        let rawHeight = abs(current.y - start.y)

        let width = max(rawWidth, minDimension)
        let height = max(rawHeight, minDimension)

        let originX: CGFloat = rawWidth < minDimension
            ? (start.x + current.x) / 2 - width / 2
            : min(start.x, current.x)
        let originY: CGFloat = rawHeight < minDimension
            ? (start.y + current.y) / 2 - height / 2
            : min(start.y, current.y)

        let rect = CGRect(x: originX, y: originY, width: width, height: height)
        let cornerRadius = min(14, min(width, height) * 0.24)
        return .roundedRect(rect: rect, cornerRadius: cornerRadius)
    }

    private func screen(containing point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { $0.frame.contains(point) }
    }

    private func bestScaleFactor(for frame: CGRect) -> CGFloat {
        NSScreen.screens
            .filter { $0.frame.intersects(frame) }
            .map(\.backingScaleFactor)
            .max() ?? 2.0
    }
}

// MARK: - Highlight Shape Specification

private enum HighlightShapeSpec: Equatable {
    case circle(rect: CGRect)
    case roundedRect(rect: CGRect, cornerRadius: CGFloat)

    var boundingRect: CGRect {
        switch self {
        case .circle(let rect):
            return rect
        case .roundedRect(let rect, _):
            return rect
        }
    }
}

// MARK: - Core Animation GPU Canvas View

/// 纯图层驱动视图（不重写 draw(_:)，根图层 0 字节纹理开销）
private final class HighlightCanvasView: NSView {
    // MARK: - Sublayers

    private let tintLayer = CAShapeLayer()
    private let outerBloomLayer = CAShapeLayer()
    private let innerBloomLayer = CAShapeLayer()
    private let gradientContainerLayer = CALayer()
    private let conicGradientLayer = CAGradientLayer()
    private let strokeMaskLayer = CAShapeLayer()
    private let innerHairlineLayer = CAShapeLayer()
    private let rippleLayer = CAShapeLayer()

    // MARK: - State

    private var settings: HighlightSettings
    private var lastShapeSpec: HighlightShapeSpec?
    private var isAnimating = false
    private let rotationAnimationKey = "com.aura.conicRotation"

    // MARK: - Initialization

    init(settings: HighlightSettings) {
        self.settings = settings
        super.init(frame: .zero)
        setupLayers()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Layer Hierarchy Setup

    private func setupLayers() {
        wantsLayer = true
        guard let rootLayer = layer else { return }
        rootLayer.isGeometryFlipped = false
        rootLayer.backgroundColor = nil

        // 1. 区域聚光微弱底色层
        tintLayer.fillColor = nil
        tintLayer.strokeColor = nil

        // 2. 双层矢量外发光（避免高斯阴影模糊在 120Hz 大矩形拖拽时的离屏光栅化开销）
        outerBloomLayer.fillColor = nil
        outerBloomLayer.lineCap = .round
        outerBloomLayer.lineJoin = .round

        innerBloomLayer.fillColor = nil
        innerBloomLayer.lineCap = .round
        innerBloomLayer.lineJoin = .round

        // 3. 圆锥渐变描边容器 + 遮罩
        conicGradientLayer.type = .conic
        conicGradientLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        conicGradientLayer.endPoint = CGPoint(x: 1.0, y: 0.5)

        strokeMaskLayer.fillColor = nil
        strokeMaskLayer.strokeColor = CGColor(gray: 1.0, alpha: 1.0)
        strokeMaskLayer.lineCap = .round
        strokeMaskLayer.lineJoin = .round

        gradientContainerLayer.addSublayer(conicGradientLayer)
        gradientContainerLayer.mask = strokeMaskLayer

        // 4. 高对比度玻璃内高光细线
        innerHairlineLayer.fillColor = nil
        innerHairlineLayer.strokeColor = CGColor(gray: 1.0, alpha: 0.32)
        innerHairlineLayer.lineWidth = 1.0

        // 5. 点击瞬间脉冲波纹层
        rippleLayer.fillColor = nil
        rippleLayer.opacity = 0.0

        rootLayer.addSublayer(tintLayer)
        rootLayer.addSublayer(outerBloomLayer)
        rootLayer.addSublayer(innerBloomLayer)
        rootLayer.addSublayer(gradientContainerLayer)
        rootLayer.addSublayer(innerHairlineLayer)
        rootLayer.addSublayer(rippleLayer)

        applyThemeStyle()
    }

    // MARK: - Configuration Updates

    func updateSettings(_ newSettings: HighlightSettings) {
        let previous = settings
        settings = newSettings
        applyThemeStyle()

        if previous.animateGradient != newSettings.animateGradient {
            if isAnimating {
                syncRotationAnimation()
            }
        }

        if let currentShape = lastShapeSpec {
            renderShape(currentShape)
        }
    }

    func updateBackingScale(_ scale: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let layers: [CALayer] = [
            tintLayer,
            outerBloomLayer,
            innerBloomLayer,
            gradientContainerLayer,
            conicGradientLayer,
            strokeMaskLayer,
            innerHairlineLayer,
            rippleLayer
        ]
        for sublayer in layers {
            sublayer.contentsScale = scale
        }
        CATransaction.commit()
    }

    // MARK: - Animation Lifecycle

    func activateAnimations() {
        isAnimating = true
        syncRotationAnimation()
    }

    func deactivateAndReleaseResources() {
        isAnimating = false
        lastShapeSpec = nil

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        conicGradientLayer.removeAnimation(forKey: rotationAnimationKey)
        rippleLayer.removeAllAnimations()
        rippleLayer.opacity = 0.0

        tintLayer.path = nil
        outerBloomLayer.path = nil
        innerBloomLayer.path = nil
        strokeMaskLayer.path = nil
        innerHairlineLayer.path = nil
        rippleLayer.path = nil

        gradientContainerLayer.frame = .zero
        conicGradientLayer.frame = .zero
        CATransaction.commit()
    }

    // MARK: - High-Frequency Shape Rendering

    func renderShape(_ spec: HighlightShapeSpec) {
        lastShapeSpec = spec

        let lineWidth = settings.borderThickness.lineWidth
        let margin = max(lineWidth * 3.2, 18.0)
        let targetRect = spec.boundingRect
        let containerFrame = targetRect.insetBy(dx: -margin, dy: -margin).integral

        let localRect = CGRect(
            x: targetRect.minX - containerFrame.minX,
            y: targetRect.minY - containerFrame.minY,
            width: targetRect.width,
            height: targetRect.height
        )

        let localPath = buildCGPath(for: spec, in: localRect)
        let innerRect = localRect.insetBy(dx: lineWidth * 0.5, dy: lineWidth * 0.5)
        let innerPath: CGPath? = innerRect.width > 4 && innerRect.height > 4
            ? buildCGPath(for: spec, in: innerRect)
            : nil

        // 确保旋转 360° 时圆锥渐变图层完全覆盖矩形四角
        let diagonal = ceil(hypot(containerFrame.width, containerFrame.height)) + 4.0

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 填充与外发光层仅占据高亮形状局部边界，不分配全屏纹理
        tintLayer.frame = containerFrame
        tintLayer.path = localPath

        outerBloomLayer.frame = containerFrame
        outerBloomLayer.path = localPath
        outerBloomLayer.lineWidth = lineWidth + 10.0

        innerBloomLayer.frame = containerFrame
        innerBloomLayer.path = localPath
        innerBloomLayer.lineWidth = lineWidth + 4.5

        // 圆锥渐变容器与遮罩
        gradientContainerLayer.frame = containerFrame
        strokeMaskLayer.frame = gradientContainerLayer.bounds
        strokeMaskLayer.lineWidth = lineWidth
        strokeMaskLayer.path = localPath

        let currentTransform = conicGradientLayer.transform
        conicGradientLayer.transform = CATransform3DIdentity
        conicGradientLayer.bounds = CGRect(x: 0, y: 0, width: diagonal, height: diagonal)
        conicGradientLayer.position = CGPoint(
            x: containerFrame.width * 0.5,
            y: containerFrame.height * 0.5
        )
        conicGradientLayer.transform = currentTransform

        innerHairlineLayer.frame = containerFrame
        innerHairlineLayer.path = innerPath

        CATransaction.commit()
    }

    // MARK: - Click Ripple Micro-Interaction

    func triggerClickRipple(at point: CGPoint, diameter: CGFloat) {
        let rippleSize = max(diameter, 48.0)
        let frame = CGRect(
            x: point.x - rippleSize / 2,
            y: point.y - rippleSize / 2,
            width: rippleSize,
            height: rippleSize
        )
        let localCircle = CGPath(
            ellipseIn: CGRect(x: 0, y: 0, width: rippleSize, height: rippleSize),
            transform: nil
        )

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rippleLayer.removeAllAnimations()
        rippleLayer.frame = frame
        rippleLayer.path = localCircle
        rippleLayer.lineWidth = max(settings.borderThickness.lineWidth * 0.65, 2.0)
        rippleLayer.strokeColor = settings.colorTheme.primaryCGColor
        rippleLayer.transform = CATransform3DIdentity
        CATransaction.commit()

        let scaleAnim = CABasicAnimation(keyPath: "transform.scale")
        scaleAnim.fromValue = 0.68
        scaleAnim.toValue = 1.38

        let opacityAnim = CABasicAnimation(keyPath: "opacity")
        opacityAnim.fromValue = 0.65
        opacityAnim.toValue = 0.0

        let group = CAAnimationGroup()
        group.animations = [scaleAnim, opacityAnim]
        group.duration = 0.36
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.isRemovedOnCompletion = true

        rippleLayer.opacity = 0.0
        rippleLayer.add(group, forKey: "com.aura.clickRipple")
    }

    // MARK: - Private Styling & Helpers

    private func applyThemeStyle() {
        let theme = settings.colorTheme
        let baseColor = theme.primaryCGColor
        let glowFactor = CGFloat(settings.glowIntensity)
        let fillAlpha = CGFloat(settings.fillOpacity)

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        conicGradientLayer.colors = theme.cgColors

        tintLayer.fillColor = fillAlpha > 0.002
            ? baseColor.copy(alpha: fillAlpha)
            : nil

        outerBloomLayer.strokeColor = glowFactor > 0.01
            ? baseColor.copy(alpha: 0.13 * glowFactor)
            : nil

        innerBloomLayer.strokeColor = glowFactor > 0.01
            ? baseColor.copy(alpha: 0.28 * glowFactor)
            : nil

        CATransaction.commit()
    }

    private func syncRotationAnimation() {
        conicGradientLayer.removeAnimation(forKey: rotationAnimationKey)

        let shouldAnimate = settings.animateGradient &&
            !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard shouldAnimate else { return }

        let rotation = CABasicAnimation(keyPath: "transform.rotation.z")
        rotation.fromValue = 0.0
        rotation.toValue = CGFloat.pi * 2.0
        rotation.duration = 2.4
        rotation.repeatCount = .infinity
        rotation.isRemovedOnCompletion = false
        conicGradientLayer.add(rotation, forKey: rotationAnimationKey)
    }

    private func buildCGPath(for spec: HighlightShapeSpec, in localRect: CGRect) -> CGPath {
        switch spec {
        case .circle:
            return CGPath(ellipseIn: localRect, transform: nil)
        case .roundedRect(_, let cornerRadius):
            let clampedCorner = min(
                cornerRadius,
                min(localRect.width, localRect.height) * 0.5
            )
            return CGPath(
                roundedRect: localRect,
                cornerWidth: clampedCorner,
                cornerHeight: clampedCorner,
                transform: nil
            )
        }
    }
}
