import Perception
// SPDX-License-Identifier: GPL-3.0-only
import AweCore
// Modified for iOS 17, 2026-12-28
import SwiftUI

/// 首页：几面卡片墙并排，点标题或者左右划切换。看视频时往回划，就缩回墙上它自己的那张
struct WallScreen: View {
    let zoom: Namespace.ID
    @Environment(AweClient.self) private var client
    @Environment(Router.self) private var router
    @State private var at: Stream? = StreamOrder.shared.first

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        TabView(selection: $at) {
            ForEach(StreamOrder.shared.shown, id: \.self) { s in
                page(s).tag(Optional(s))
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .clipped()
        .change16(of: at) { _, s in if let s, router.path.isEmpty { router.stream = s } }
        .change16(of: router.stream) { _, s in if router.path.isEmpty, at != s { withAnimation(.smooth16(duration: 0.3)) { at = s } } }
        // 看视频时换了频道，这边盖在底下不跟着动，露出来再对上
        .change16(of: router.path.isEmpty) { _, shown in if shown { at = router.stream } }
        // 墙一直在栈底，真正露出来才算
        .change16(of: router.path.isEmpty) { _, shown in if shown { client.warmUp() } }
        .change16(of: Locator.shared.city) { old, _ in
            guard old != nil else { return }
            router.nearby.reset()
            Task { await router.nearby.reload() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if let s = router.left, let post = router.model(s).current { ResumePill(post: post, zoom: zoom).padding(.bottom, 6) } }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) { StreamTabs() }
            // 不是系统按钮，留在顶上那一行，不进侧栏
            ToolbarItem(placement: .navigationBarTrailing) {
                Image(systemName: "magnifyingglass").font(.title3.weight(.semibold)).frame(width: 44, height: 44).contentShape(Rectangle())
                    .onTapGesture { router.open(.search) }
                    .accessibilityAddTraits(.isButton).accessibilityLabel("搜索")
            }

            ToolbarItemGroup(placement: .navigationBarTrailing) {
                icon16("消息", systemImage: "bubble") { router.open(.messages) }.badge(router.allUnread)
                icon16("我", systemImage: "person") { router.open(.me) }
            }
        }
    }

    @ViewBuilder private func page(_ s: Stream) -> some View {
        switch s {
        case .recommended: Wall(model: router.recommended, zoom: zoom)
        case .following: Wall(model: router.following, zoom: zoom)
        case .nearby:
            Group { if Locator.shared.city == nil { CityMissing().frame(maxHeight: .infinity) } else { Wall(model: router.nearby, zoom: zoom) } }
                // 划到这里才问位置
                .task(id: router.stream) { if router.stream == .nearby { await Locator.shared.locateIfNeeded() } }
        case .live: LiveGrid(isFront: router.stream == .live && router.path.isEmpty)
        }
    }
}

/// 刚才看的那条，点了回去接着看
private struct ResumePill: View {
    let post: Post
    let zoom: Namespace.ID
    @Environment(Router.self) private var router
    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        Button(action: router.resume) {
            HStack(spacing: 10) {
                RemoteImage(url: post.poster, pixels: 120).frame(width: 34, height: 34).clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 1) {
                    Text("回到刚才的视频").font(.footnote.weight(.semibold))
                    Text(post.author.name).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
                Image(systemName: post.live != nil ? "dot.radiowaves.left.and.right" : post.isGallery ? "photo" : "play.fill").font(.system(size: 13, weight: .semibold))
                    .frame(width: 26)
            }
            .padding(.leading, 7).padding(.trailing, 10).frame(height: 48).frame(maxWidth: 240)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .aweMaterial(.regular.tint(.page.opacity(0.5)), in: .capsule)

        .fixedSize()
    }
}

private struct Wall: View {
    let model: FeedModel
    let zoom: Namespace.ID
    @Environment(Router.self) private var router
    @State private var scroll = ScrollLink17()
    @State private var shelf = Shelf()
    @State private var height: CGFloat = 0

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        ScrollView {
            CardWall(posts: model.posts, shelf: shelf, zoom: zoom) { i in
                model.start(at: i)
                if let s = Stream.allCases.first(where: { router.model($0) === model }) { router.stream = s }
                router.open(.feed)
            } loadMore: { await model.loadMore() }
            .background(ScrollProbe17(link: scroll))
        }

        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .refreshable { await model.reload() }
        .overlay { FeedPlaceholder(model: model) }
        .task { await model.loadIfNeeded() }
        // 看到哪条，墙就先滚到哪条，缩回来时才落得准
        .change16(of: model.index) {
            shelf.arrange(model.posts)
            if shelf.places.indices.contains(model.index) { scroll.jump(y: max(shelf.places[model.index].frame.midY - height / 2, 0)) }
        }
    }
}

struct FeedPlaceholder: View {
    let model: FeedModel
    @Environment(Router.self) private var router

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        switch model.phase {
        case .ready: EmptyView()
        case .loading: ProgressView().controlSize(.large)
        case .empty: Empty16("暂无内容", systemImage: "play.rectangle")
        case .needsLogin:
            Empty16 { Label("登录后查看关注", systemImage: "person.2") } actions: {
                Button("登录") { router.showsLogin = true }.buttonStyle(.bordered)
            }
        case .failed(let why):
            Empty16 { Label("无法加载", systemImage: "wifi.exclamationmark") } description: { Text(why) } actions: {
                Button("重试") { Task { await model.reload() } }.buttonStyle(.bordered)
            }
        }
    }
}
