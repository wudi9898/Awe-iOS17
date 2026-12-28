import Perception
// SPDX-License-Identifier: GPL-3.0-only
import AweCore
// Modified for iOS 17, 2026-12-28
import SwiftUI

/// 登录走抖音自己的登录页，这里只是换了一层原生界面。
/// 一张贴着底边的小卡片，内容多高它就多高，盖在当前页面上，底下的东西都不动
struct LoginScreen: View {
    private enum Step { case phone, code, qr }
    @StateObject private var session = LoginSession()
    @Environment(\.dismiss) private var dismiss
    @State private var step: Step = .phone
    @State private var phone = ""
    @State private var code = ""
    @State private var content: CGFloat = 220
    @State private var base: CGFloat = 0
    @State private var strip: CGFloat = 0
    @FocusState private var focused: Step?

    /// 上次用的区号
    @AppStorage("login.area") private var areaID = Area.china.id
    @State private var picksArea = false

    private var area: Area { Area.all.first { $0.id == areaID } ?? .china }
    /// 国内固定 11 位，别处长短不一
    private var digits: ClosedRange<Int> { area.code == "+86" ? 11...11 : 5...15 }
    private var phoneReady: Bool { digits.contains(phone.count) }

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        ZStack {
            if !session.needsWeb { card }
            verificationHost
                .allowsHitTesting(session.needsWeb)
                .accessibilityHidden(!session.needsWeb)
        }
        .presentationDetents(session.needsWeb ? [.large] : [.height(content - base)])
        .presentationDragIndicator(.hidden)
        .quietSheet()
        // 让人看清「登录成功」再收起来
        .task(id: session.isSignedIn) {
            guard session.isSignedIn else { return }
            focused = nil
            try? await Task.sleep(for: .seconds(1.1))
            if !Task.isCancelled { dismiss() }
        }
        .feedback16(.success, trigger: session.isSignedIn)
        .feedback16(.impact, trigger: session.scan) { _, now in now != .waiting }
    }

    @State private var verificationWaited = false

    /// 始终挂载同一个 WebHost，验证弹出时只改变尺寸和可见性。
    private var verificationHost: some View {
        GeometryReader { geo in
            WithPerceptionTracking {
            VStack(spacing: 0) {
                if session.needsWeb {
                    HStack {
                        Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }
                            .accessibilityLabel("关闭")
                        Spacer()
                        Text("安全验证").font(.headline)
                        Spacer()
                        Button { session.restart(); go(.phone) } label: { Image(systemName: "arrow.clockwise").frame(width: 44, height: 44) }
                            .accessibilityLabel("重新开始")
                    }
                    .padding(.horizontal, 8)
                }
                WebHost(view: session.webView)
                    .frame(width: session.needsWeb ? geo.size.width : 420,
                           height: session.needsWeb ? nil : 760)
                    .frame(maxHeight: session.needsWeb ? .infinity : nil)
                    .scaleEffect(session.needsWeb ? 1 : 0.01)
                    .opacity(session.needsWeb ? 1 : 0.01)
                if session.needsWeb, let message = session.verificationError ?? (verificationWaited ? "如果验证区域仍是空白，请点右上角重新开始，或换 Wi-Fi 再试。" : nil) {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center).padding(12)
                        .frame(maxWidth: .infinity)
                        .background(.regularMaterial)
                }
            }
            }
        }
        .task(id: session.needsWeb) {
            verificationWaited = false
            guard session.needsWeb else { return }
            focused = nil
            try? await Task.sleep(for: .seconds(10))
            if !Task.isCancelled { verificationWaited = true }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text(step == .code ? "输入验证码" : step == .qr ? "扫码登录" : "登录抖音").font(.title2.bold()).contentTransition(.opacity)
                Spacer()
                icon16(step == .qr ? "手机号登录" : "扫码登录", systemImage: step == .qr ? "iphone" : "qrcode") { go(step == .qr ? .phone : .qr) }
                    .labelStyle(.iconOnly).font(.system(size: 19, weight: .medium)).buttonStyle(.plain)

                    .frame(width: 44, height: 44).contentShape(Rectangle()).padding(.trailing, -10)
            }
            switch step {
            case .phone: phoneStep.transition(.opacity)
            case .code: codeStep.transition(.opacity)
            case .qr: qrStep.transition(.opacity)
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 24)
        .padding(.trailing, strip)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { content = $0 }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.container, edges: [.horizontal, .bottom])
        // Duo 外屏的系统栏只在上半截：卡片在底下时用满宽度，被键盘顶上去了才让
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY < 300 ? $0.safeAreaInsets.trailing : 0 } action: { strip = $0 }
        .onGeometryChange(for: CGFloat.self) { min($0.safeAreaInsets.bottom, 40) } action: { base = $0 }
        .task(id: step) {
            // 切换后再聚焦新输入框，不复用手机号框的焦点。
            await Task.yield()
            guard !Task.isCancelled, !session.needsWeb, !session.isSignedIn else { return }
            focused = step == .qr ? nil : step
        }
    }

    private var phoneStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            field(canContinue: phoneReady) {
                Button { picksArea = true } label: {
                    HStack(spacing: 3) {
                        Text(area.code).monospacedDigit()
                        Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(.secondary).frame(height: 54).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("区号 \(area.name) \(area.code)")
                .sheet(isPresented: $picksArea, onDismiss: { focused = .phone }) {
                    AreaPicker(area: area) { areaID = $0.id; phone = String(phone.prefix(digits.upperBound)) }
                }
                TextField("手机号", text: $phone).keyboardType(.numberPad).textContentType(.telephoneNumber).focused($focused, equals: .phone)
                    .change16(of: phone) { _, v in
                        // 自动填充会带上区号和空格
                        let filled = Area.split(v, now: area)
                        if let a = filled?.0, a != area { areaID = a.id }
                        let d = filled?.1 ?? v.filter(\.isNumber)
                        let n = String((area.code == "+86" && d.count > 11 && d.hasPrefix("86") ? d.dropFirst(2) : d[...]).prefix(digits.upperBound))
                        if n != v { phone = n }
                    }
            } next: { session.sendCode(to: phone, area: area); code = ""; go(.code) }
            note(session.message, "")
        }
        .padding(.top, 14)
    }

    private var codeStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            field(canContinue: code.count >= 4) {
                TextField("验证码", text: $code).keyboardType(.numberPad).textContentType(.oneTimeCode).focused($focused, equals: .code)
                    .monospacedDigit().tracking(code.isEmpty ? 0 : 4)
                    .change16(of: code) { old, v in
                        let n = String(v.filter(\.isNumber).prefix(6))
                        if n != v { code = n; return }
                        // 填满六位，或者短信里的码一次填进来，就直接登录
                        if n.count == 6 || n.count - old.count >= 4 { signIn() }
                    }
            } next: { signIn() }
            HStack(alignment: .firstTextBaseline) {
                Button("\(area.code) \(phone)") { go(.phone) }.foregroundStyle(.secondary).monospacedDigit().accessibilityHint("修改手机号")
                Spacer()
                Button(session.countdown > 0 ? "\(session.countdown) 秒后重发" : "重新发送") { session.sendCode(to: phone, area: area) }
                    .monospacedDigit().disabled(session.countdown > 0)
                    .foregroundStyle(session.countdown > 0 ? .tertiary : .primary)
            }
            .font(.footnote.weight(.medium)).buttonStyle(.plain)
            if session.isSignedIn { note(nil, "登录成功") } else if let m = session.message { note(m, "") } else if session.isSaving { note(nil, "登录成功") } else if session.isBusy { note(nil, "正在登录") }
        }
        .padding(.top, 14)
    }

    /// 左边是码，扫了以后码淡掉，换成头像和进度；右边说现在该做什么
    private var qrStep: some View {
        HStack(spacing: 20) {
            Button { session.showQR(refresh: true) } label: {
                ZStack {
                    if let qr = session.qr {
                        Image(uiImage: qr).interpolation(.none).resizable().scaledToFit()
                            .opacity(isScanned ? 0.06 : session.isRefreshingQR || session.isQRExpired ? 0.12 : 1)
                    }
                    if isScanned { scanned.transition(.scale(scale: 0.7).combined(with: .opacity)) }
                    else if session.qr == nil || session.isRefreshingQR { ProgressView().tint(.black) }
                    else if session.isQRExpired { Image(systemName: "arrow.clockwise").font(.title2.weight(.semibold)).foregroundStyle(.black) }
                }
                .frame(width: 164, height: 164)
                .background(.white, in: RoundedRectangle(cornerRadius: 20))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .contentShape(RoundedRectangle(cornerRadius: 20))
            }
            .buttonStyle(.plain)
            // 用 disabled 会把整块压灰
            .allowsHitTesting(!isScanned)
            .accessibilityLabel(isScanned ? "已扫描" : "二维码")
            .accessibilityHint(isScanned ? "" : "更新二维码")
            VStack(alignment: .leading, spacing: 6) {
                Text(qrTitle).font(.subheadline.weight(isScanned ? .semibold : .regular)).contentTransition(.opacity)
                Text(qrDetail).font(.footnote).foregroundStyle(.secondary).contentTransition(.opacity)
                if case .scanned = session.scan, !session.isSignedIn {
                    Button("重新扫码") { session.showQR(refresh: true) }
                        .font(.footnote.weight(.medium)).buttonStyle(.plain).frame(minHeight: 32).contentShape(Rectangle())
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.top, 14).padding(.bottom, 4)
        .animation(.smooth16(duration: 0.25), value: session.isRefreshingQR)
        .animation(.smooth16(duration: 0.3), value: session.scan)
        .animation(.smooth16(duration: 0.3), value: session.isSignedIn)
        // 过期了自己换，不用人去点
        .change16(of: session.isQRExpired, initial: true) { _, old in if old { session.showQR(refresh: true) } }
    }

    private var isScanned: Bool { session.scan != .waiting || session.isSignedIn }

    private var qrTitle: String {
        if session.isSignedIn { return "登录成功" }
        return switch session.scan {
        case .waiting: session.qrNote ?? (session.isDeclined ? "登录已取消，请重新扫码" : "用另一台设备的抖音扫码")
        case .scanned: "已扫描"
        case .confirmed: session.isSaving ? "登录成功" : "正在登录"
        }
    }

    private var qrDetail: String {
        if session.isSignedIn { return "正在更新推荐" }
        return switch session.scan {
        case .waiting: session.isRefreshingQR ? "正在更新" : "点二维码刷新"
        case .scanned(let device): "在\(device.isEmpty || device == "扫码设备" ? "扫码的设备" : " \(device) ")上确认登录"
        case .confirmed: session.isSaving ? "正在登录" : "已在手机上确认"
        }
    }

    /// 头像外面转圈是正在登录，打勾是登录好了
    private var scanned: some View {
        ZStack {
            if let face = session.face { Avatar(url: face, size: 72) } else {
                Image(systemName: "person.fill").font(.system(size: 30)).foregroundStyle(.black.opacity(0.35))
                    .frame(width: 72, height: 72).background(.black.opacity(0.06), in: .circle)
            }
            if session.scan == .confirmed, !session.isSignedIn { SpinRing().frame(width: 86, height: 86) }
        }
        .overlay(alignment: .bottomTrailing) {
            if session.scan != .confirmed || session.isSignedIn {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black).background(.white, in: .circle.inset(by: -2))
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }

    /// 手机号和验证码是同一条输入框，右边的箭头往下走
    private func field(canContinue: Bool, @ViewBuilder _ content: () -> some View, next: @escaping () -> Void) -> some View {
        NextField(canContinue: canContinue, isBusy: session.isBusy, isDone: session.isSignedIn, next: next, content: content)
    }

    private func note(_ problem: String?, _ usual: String) -> some View {
        Text(problem ?? usual).font(.footnote).foregroundStyle(problem == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.brand))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func signIn() {
        guard code.count >= 4, !session.isBusy else { return }
        session.signIn(phone: phone, area: area, code: code)
    }

    private func go(_ s: Step) {
        withAnimation(.smooth16(duration: 0.3)) { step = s }
        if s == .qr { focused = nil }
        if s == .qr { session.showQR() } else { session.showPhone() }
    }
}

/// 选手机号的区号
private struct AreaPicker: View {
    let area: Area
    let pick: (Area) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        let found = text.isEmpty ? Area.all : Area.all.filter { $0.name.localizedStandardContains(text) || $0.code.contains(text) }
        NavigationStack {
            List(found) { a in
                Button { pick(a); dismiss() } label: {
                    HStack {
                        Text(a.name)
                        Text(a.code).foregroundStyle(.secondary).monospacedDigit()
                        Spacer()
                        if a == area { Image(systemName: "checkmark").fontWeight(.semibold) }
                    }
                    .contentShape(Rectangle())
                }
                .listRowBackground(Color.clear)
            }
            .buttonStyle(.plain)
            .listStyle(.plain)
            .overlay { if found.isEmpty { Empty16.search(text: text) } }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "国家、地区或区号")
            .navigationTitle("选择区号")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .fraction(0.98)])
        .quietSheet()
    }
}

/// 绕着头像转的一段弧
private struct SpinRing: View {
    @State private var turns = false
    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        Circle().trim(from: 0, to: 0.28).stroke(.black, style: .init(lineWidth: 3, lineCap: .round))
            .rotationEffect(.degrees(turns ? 360 : 0))
            .animation(.linear(duration: 0.9).repeatForever(autoreverses: false), value: turns)
            .onAppear { turns = true }
    }
}

private struct NextField<Content: View>: View {
    let canContinue: Bool
    let isBusy: Bool
    let isDone: Bool
    let next: () -> Void
    @ViewBuilder let content: Content
    private var ready: Bool { canContinue && !isBusy && !isDone }

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) { content }
            Button(action: next) {
                ZStack {
                    if isBusy { ProgressView().tint(.page) } else { Image(systemName: isDone ? "checkmark" : "arrow.right").font(.system(size: 17, weight: .semibold)) }
                }
                .foregroundStyle(ready ? AnyShapeStyle(.page) : AnyShapeStyle(.tertiary))
                .frame(width: 40, height: 40)
                .background(ready ? AnyShapeStyle(.ink) : AnyShapeStyle(.primary.opacity(0.08)), in: .circle)
            }
            .buttonStyle(.plain)
            .disabled(!ready)
            .accessibilityLabel("继续")
        }
        .font(.title3)
        .padding(.leading, 20).padding(.trailing, 7)
        .frame(height: 54)
        .background(.primary.opacity(0.08), in: .capsule)
        .animation(.smooth16(duration: 0.2), value: ready)
    }
}

/// 登录卡片总是盖在最上面那一层上：评论面板开着就从面板上弹，面板不会先被关掉
private struct LoginHost: ViewModifier {
    @Environment(Router.self) private var router
    @State private var id = UUID()
    func body(content: Content) -> some View {
        content
            .background(Color.clear.sheet(isPresented: Binding(get: { router.showsLogin && router.loginHosts.last == id }, set: { if !$0 { router.showsLogin = false } })) { LoginScreen().preferredColorScheme(router.isImmersive ? .dark : nil) })
            .onAppear { router.loginHosts.append(id) }
            .onDisappear { router.loginHosts.removeAll { $0 == id } }
    }
}

extension View {
    func hostsLogin() -> some View { modifier(LoginHost()) }

    /// 系统给半屏面板的玻璃会跟着手指发亮，换成不响应触摸的同一种玻璃
    /// dim：盖在画面上时压暗一点，浅色画面上小字也看得清
    func quietSheet(dim: Double = 0) -> some View { background(.regularMaterial) }
}

struct WebHost: UIViewRepresentable {
    let view: UIView
    func makeUIView(context: Context) -> UIView {
        let box = UIView()
        view.frame = box.bounds
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        box.addSubview(view)
        return box
    }
    func updateUIView(_ box: UIView, context: Context) {
        if view.superview !== box { view.frame = box.bounds; box.addSubview(view) }
    }
}
