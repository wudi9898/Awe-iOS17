import Perception
// SPDX-License-Identifier: GPL-3.0-only
import AweCore
// Modified for iOS 17, 2026-12-28
import SwiftUI

/// 看视频时长按画面：两边是倍速，中间出轮盘。
/// - 左右各 30%：按住 2 倍，左右滑换挡，往下滑锁定，松手后保持这个速度。
/// - 中间 40%：按住冒出轮盘，往一个方向滑高亮那颗，松手执行；松在中间就收起。
/// 识别器装在整个画面外层，压在文案或玻璃条上也算。
struct SpeedHold: UIViewRepresentable {
    let pool: PlayerPool
    @Binding var locks: Bool
    /// 画面宽度，用来分左右两边和中间
    let width: CGFloat
    /// 中间长按走轮盘：按下、手指移动、松手
    let wheel: WheelHold
    let allows: () -> Bool

    static let range: ClosedRange<Float> = 0.25...3
    private static let gear: CGFloat = 34, pull: CGFloat = 54
    /// 中间多宽算轮盘区（两边各留 30%）
    private static let middle: ClosedRange<CGFloat> = 0.3...0.7

    @MainActor final class Coordinator: NSObject {
        weak var anchor: UIView?
        var parent: SpeedHold
        init(_ parent: SpeedHold) { self.parent = parent }
        @objc func receive(_ g: UILongPressGestureRecognizer) { parent.handle(g, self) }
        enum Mode { case none, speed, wheel }
        var mode = Mode.none
        var origin = CGPoint.zero
        let hit = UIImpactFeedbackGenerator(style: .medium), tick = UISelectionFeedbackGenerator()
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> TouchAnchor17 {
        let g = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.receive(_:)))
        g.minimumPressDuration = 0.35
        let anchor = TouchAnchor17(g)
        context.coordinator.anchor = anchor
        return anchor
    }
    func updateUIView(_ v: TouchAnchor17, context: Context) { context.coordinator.parent = self }
    static func dismantleUIView(_ v: TouchAnchor17, coordinator: Coordinator) { v.detach() }
    private func handle(_ g: UILongPressGestureRecognizer, _ c: Coordinator) {
        let at = g.location(in: c.anchor)
        switch g.state {
        case .began:
            guard allows() else { c.mode = .none; return }
            let frac = width > 0 ? at.x / width : 0.5
            if Self.middle.contains(frac) {
                c.mode = .wheel
                wheel.began(at)
            } else {
                c.mode = .speed
                c.origin = at
                locks = false
                pool.boost = 2
                // 暂停着长按：直接用倍速放起来，松手后接着放
                if pool.clock.isPaused { pool.resume() }
                // 开始的那下震动交给 SwiftUI 的 sensoryFeedback（更稳），这里只把后面锁定/松手的发生器预热好
                c.hit.prepare()
                c.tick.prepare()
            }
        case .changed:
            switch c.mode {
            case .wheel: wheel.moved(at)
            case .speed:
                let down = at.y - c.origin.y > Self.pull
                if down != locks { locks = down; c.hit.impactOccurred(intensity: 0.7) }
                // 往下锁的时候手会歪，挡位不再跟着变
                guard !down else { return }
                let steps = Float(((at.x - c.origin.x) / Self.gear).rounded(.towardZero))
                let speed = min(max(2 + steps * 0.25, Self.range.lowerBound), Self.range.upperBound)
                if speed != pool.boost { pool.boost = speed; c.tick.selectionChanged(); c.tick.prepare() }
            case .none: break
            }
        case .ended, .cancelled, .failed:
            switch c.mode {
            case .wheel: wheel.ended()
            case .speed:
                if g.state == .ended, locks, let b = pool.boost { pool.rate = b }
                pool.boost = nil
                locks = false
                c.hit.impactOccurred()
            case .none: break
            }
            c.mode = .none
        default: break
        }
    }
}

/// 轮盘手势的回调：按下在哪、手指移到哪、松手
struct WheelHold {
    var began: (CGPoint) -> Void = { _ in }
    var moved: (CGPoint) -> Void = { _ in }
    var ended: () -> Void = {}
}

extension Float {
    /// 2× / 1.25×
    var speed: String { "\(Double(self).formatted(.number.precision(.fractionLength(0...2))))×" }
}

/// 按住时的提示，平时就在玻璃条里；面板开着、玻璃条收起来的时候单独浮在画面上
struct SpeedLabel: View {
    let speed: Float
    let locks: Bool
    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        HStack(spacing: 8) {
            Image(systemName: locks ? "lock.fill" : "forward.fill").font(.footnote)
                .frame(width: 20)
            Text(speed.speed).font(.title3.weight(.semibold)).monospacedDigit().contentTransition(.identity)
            Text(locks ? "松手后保持" : "左右换挡，下滑锁定").font(.footnote).foregroundStyle(.white.opacity(0.65)).contentTransition(.opacity)
        }
        .foregroundStyle(.white)
        .animation(.snappy16(duration: 0.18), value: speed)
        .animation(.snappy16(duration: 0.18), value: locks)
        .accessibilityElement(children: .combine)
    }
}
