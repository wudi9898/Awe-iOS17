import Perception
// SPDX-License-Identifier: GPL-3.0-only
import AweCore
// Modified for iOS 17, 2026-12-28
import SwiftUI

/// 四条流。首页和看视频的页面共用一个选择，在哪边切另一边都跟着
enum Stream: String, Codable, Hashable, CaseIterable {
    case live, nearby, following, recommended
    @MainActor var title: String {
        switch self {
        case .recommended: "推荐"
        case .following: "关注"
        case .nearby: Locator.shared.city?.name ?? "同城"
        case .live: "直播"
        }
    }
}

/// 频道从左到右怎么排、哪几个不要，设置里可以改
@MainActor
@Perceptible
final class StreamOrder {
    static let shared = StreamOrder()
    var all: [Stream] { didSet { UserDefaults.standard.set(all.map(\.rawValue), forKey: "streams.order") } }
    private(set) var hidden: Set<Stream> { didSet { UserDefaults.standard.set(hidden.map(\.rawValue), forKey: "streams.hidden") } }
    var shown: [Stream] { all.filter { !hidden.contains($0) } }
    /// 打开时先放哪个
    var first: Stream { shown.contains(.recommended) ? .recommended : shown.last ?? .recommended }

    private init() {
        let d = UserDefaults.standard, saved = (d.stringArray(forKey: "streams.order") ?? []).compactMap(Stream.init)
        // 以后多了频道，旧的排法里没有的补在后面
        all = saved + Stream.allCases.filter { !saved.contains($0) }
        hidden = Set((d.stringArray(forKey: "streams.hidden") ?? []).compactMap(Stream.init))
        if shown.isEmpty { hidden = [] }
    }

    func show(_ s: Stream, _ on: Bool) { if on { hidden.remove(s) } else if shown.count > 1 { hidden.insert(s) } }
}

/// 直播、深圳、关注、推荐：写成一行字，当前的亮着。已经在同城了，再点城市名就是换城市
struct StreamTabs: View {
    @Environment(Router.self) private var router
    @State private var picksCity = false

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        HStack(spacing: 16) {
            ForEach(StreamOrder.shared.shown, id: \.self) { s in
                let isOn = router.stream == s
                TextTab(title: s.title, isOn: isOn, mark: s == .nearby && isOn && Locator.shared.city != nil ? "chevron.down" : nil) {
                    if s == .nearby, isOn { picksCity = true } else { withAnimation(.smooth16(duration: 0.3)) { router.stream = s } }
                }
                .background { if s == .nearby { Color.clear.sheet(isPresented: $picksCity) { CityPicker() } } }
            }
        }
        .fixedSize()
        .animation(.smooth16(duration: 0.2), value: router.stream)
        .feedback16(.selection, trigger: router.stream)
    }
}

/// 看视频时左右划换流，顶上浮出现在这一条的名字，停稳一秒就走。同城的名字点了是换城市
struct StreamFlash: View {
    let stream: Stream
    /// 正在横着划
    let isSwiping: Bool
    /// 常驻：一直显示当前频道的胶囊（视频页顶部用），不自动隐藏
    var persistent = false
    @State private var isShown = false
    @State private var picksCity = false

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        ZStack {
            if isShown || isSwiping || persistent {
                Button { if stream == .nearby { picksCity = true } } label: {
                    VStack(spacing: 5) {
                        HStack(spacing: 4) {
                            Text(stream.title).font(.system(size: 17, weight: .bold)).contentTransition(.opacity)
                            if stream == .nearby, Locator.shared.city != nil { Image(systemName: "chevron.down").font(.system(size: 11, weight: .heavy)) }
                        }
                        // 一共几条，现在在第几条
                        HStack(spacing: 4) {
                            ForEach(StreamOrder.shared.shown, id: \.self) { s in Capsule().fill(.white.opacity(s == stream ? 1 : 0.35)).frame(width: s == stream ? 12 : 4, height: 3) }
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).frame(height: 46)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .aweMaterial(.regular.tint(.black.opacity(0.15)), in: .capsule)
                .transition(AnyTransition.opacity.combined(with: .offset(y: -8)))
            }
        }
        .animation(.smooth16(duration: 0.28), value: isShown || isSwiping)
        .animation(.smooth16(duration: 0.22), value: stream)
        .background(Color.clear.sheet(isPresented: $picksCity) { CityPicker().preferredColorScheme(.dark) })
        .feedback16(.selection, trigger: stream)
        .task(id: "\(stream)|\(isSwiping)|\(picksCity)|\(Locator.shared.city?.code ?? "")") {
            if persistent { return }
            guard started, !isSwiping else { started = true; isShown = isSwiping; return }
            isShown = true
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { isShown = false }
        }
    }

    /// 刚打开不闪，换了才闪
    @State private var started = false
}

/// 视频页顶部的频道胶囊：平时只露当前一个；左右切换时展开成三个（当前居中）跟着转，停一秒收回。横划或点都能切
struct ChannelBar: View {
    @Environment(Router.self) private var router
    /// 正在横着划
    let isSwiping: Bool
    @State private var expanded = false
    @State private var collapse: Task<Void, Never>?
    @State private var picksCity = false

    /// 展开时露出来的三个：当前这个尽量居中，到头就贴边
    private var window: [Stream] {
        let all = StreamOrder.shared.shown
        guard all.count > 3, let i = all.firstIndex(of: router.stream) else { return all }
        let start = min(max(i - 1, 0), all.count - 3)
        return Array(all[start ..< start + 3])
    }

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        HStack(spacing: 16) {
            ForEach(expanded ? window : [router.stream], id: \.self) { s in
                let on = router.stream == s
                Button {
                    if s == .nearby, on { picksCity = true } else { withAnimation(.smooth16(duration: 0.3)) { router.stream = s } }
                } label: {
                    VStack(spacing: 3) {
                        HStack(spacing: 3) {
                            Text(s.title).font(.subheadline.weight(on ? .bold : .medium)).fixedSize()
                            if s == .nearby, on, Locator.shared.city != nil { Image(systemName: "chevron.down").font(.system(size: 10, weight: .heavy)) }
                        }
                        .foregroundStyle(on ? .white : .white.opacity(0.55))
                        Capsule().fill(.white).frame(width: 15, height: 2.5).opacity(on ? 1 : 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .background { if s == .nearby { Color.clear.sheet(isPresented: $picksCity) { CityPicker().preferredColorScheme(.dark) } } }
                .transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16).frame(height: 40)
        .aweMaterial(.regular.tint(.black.opacity(0.07)), in: .capsule)
        .animation(.smooth16(duration: 0.3), value: expanded)
        .animation(.smooth16(duration: 0.28), value: router.stream)
        .feedback16(.selection, trigger: router.stream)
        // 划动或切了频道就展开；停一秒收回一个
        .change16(of: isSwiping) { _, now in if now { show() } else { hideLater() } }
        .change16(of: router.stream) { show(); hideLater() }
    }

    private func show() {
        collapse?.cancel()
        if !expanded { withAnimation(.smooth16(duration: 0.3)) { expanded = true } }
    }

    private func hideLater() {
        collapse?.cancel()
        collapse = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled, !isSwiping else { return }
            withAnimation(.smooth16(duration: 0.3)) { expanded = false }
        }
    }
}
