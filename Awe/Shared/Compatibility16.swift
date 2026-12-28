// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import UIKit

extension Animation {
    static var smooth16: Animation { .easeInOut(duration: 0.35) }
    static var snappy16: Animation { .spring(response: 0.3, dampingFraction: 0.85) }
    static func smooth16(duration: Double) -> Animation { .easeInOut(duration: duration) }
    static func snappy16(duration: Double) -> Animation { .spring(response: duration, dampingFraction: 0.85) }
    static func bouncy16(duration: Double, extraBounce: Double) -> Animation { .spring(response: duration, dampingFraction: 0.82 - extraBounce) }
    static func spring16(duration: Double, bounce: Double = 0) -> Animation { .spring(response: duration, dampingFraction: 1 - bounce) }
}
extension UIView {
    static func animate16(springDuration: TimeInterval, bounce: CGFloat, options: AnimationOptions = [], animations: @escaping () -> Void) {
        UIView.animate(withDuration: springDuration, delay: 0, usingSpringWithDamping: 1 - bounce, initialSpringVelocity: 0, options: options, animations: animations, completion: nil)
    }
}
@MainActor func icon16(_ text: String, systemImage: String, role: ButtonRole? = nil, action: @escaping () -> Void) -> some View {
    Button(role: role, action: action) { Label(text, systemImage: systemImage) }
}
struct Empty16: View {
    let contents: AnyView
    init(_ title: String, systemImage: String, description: Text? = nil) {
        contents = AnyView(VStack(spacing: 12) { Image(systemName: systemImage).font(.largeTitle); Text(title).font(.headline); description?.foregroundColor(.secondary) })
    }
    init<L: View,D: View,A: View>(@ViewBuilder label: () -> L, @ViewBuilder description: () -> D, @ViewBuilder actions: () -> A) {
        contents = AnyView(VStack(spacing: 12) { label().font(.headline); description().foregroundColor(.secondary); actions() })
    }
    init<L: View,A: View>(@ViewBuilder label: () -> L, @ViewBuilder actions: () -> A) {
        self.init(label: label, description: { EmptyView() }, actions: actions)
    }
    static func search(text: String) -> Self { Self("没有搜索结果", systemImage: "magnifyingglass", description: Text(text)) }
    var body: some View { contents.multilineTextAlignment(.center).padding().frame(maxWidth: .infinity, maxHeight: .infinity) }
}
enum Feedback16 {
    case selection, success, error, impact, weighted(UIImpactFeedbackGenerator.FeedbackStyle, CGFloat)
    static func impact(weight: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat = 1) -> Self { .weighted(weight, intensity) }
    @MainActor func play() {
        switch self {
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .impact: UIImpactFeedbackGenerator().impactOccurred()
        case .weighted(let w, let i): UIImpactFeedbackGenerator(style: w).impactOccurred(intensity: i)
        }
    }
}
extension View {
    func change16<V: Equatable>(of value: V, initial: Bool = false, _ run: @escaping (V,V) -> Void) -> some View {
        onAppear { if initial { run(value,value) } }.onChange(of: value) { [value] new in run(value,new) }
    }
    func change16<V: Equatable>(of value: V, initial: Bool = false, _ run: @escaping () -> Void) -> some View {
        change16(of: value, initial: initial) { _,_ in run() }
    }
    @MainActor func feedback16<V: Equatable>(_ effect: Feedback16, trigger: V, condition: @escaping (V,V) -> Bool = { _,_ in true }) -> some View {
        change16(of: trigger) { old,new in if condition(old,new) { effect.play() } }
    }
    @MainActor func feedback16<V: Equatable>(trigger: V, _ make: @escaping (V,V) -> Feedback16?) -> some View {
        change16(of: trigger) { old,new in make(old,new)?.play() }
    }
}
