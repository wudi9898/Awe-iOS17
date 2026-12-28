import Perception
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import UIKit

struct Material17 {
    var color: Color = .clear
    var visible = true
    static let regular = Self()
    static let identity = Self(visible: false)
    func interactive() -> Self { self }
    func tint(_ c: Color) -> Self { Self(color: c) }
}
extension View {
    func aweMaterial<S: Shape>(_ style: Material17, in shape: S) -> some View {
        background {
            if style.visible {
                shape.fill(.ultraThinMaterial).overlay(shape.fill(style.color))
                    .overlay(shape.stroke(.white.opacity(0.14), lineWidth: 0.6))
                    .allowsHitTesting(false)
            }
        }
    }
}
@MainActor final class ScrollLink17 {
    weak var view: UIScrollView?
    func jump(y: CGFloat) {
        guard let v = view else { return }
        let end = v.contentSize.height - v.bounds.height + v.adjustedContentInset.bottom
        v.setContentOffset(CGPoint(x: v.contentOffset.x, y: max(-v.adjustedContentInset.top, min(y, end))), animated: false)
    }
}
struct ScrollProbe17: UIViewRepresentable {
    let link: ScrollLink17
    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ v: UIView, context: Context) {
        DispatchQueue.main.async { [weak v] in
            var node = v?.superview
            while let n = node {
                if let scroll = n as? UIScrollView { link.view = scroll; break }
                node = n.superview
            }
        }
    }
}
final class TouchAnchor17: UIView, UIGestureRecognizerDelegate {
    let recognizer: UIGestureRecognizer
    init(_ g: UIGestureRecognizer) {
        recognizer = g
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        g.delegate = self
    }
    required init?(coder: NSCoder) { fatalError() }
    func detach() { recognizer.view?.removeGestureRecognizer(recognizer) }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        detach()
        window?.addGestureRecognizer(recognizer)
    }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard bounds.contains(touch.location(in: self)), let root = window?.rootViewController, root.presentedViewController == nil else { return false }
        var node: UIView? = self
        while let v = node {
            if v.isHidden || v.alpha < 0.01 { return false }
            node = v.superview
        }
        return true
    }
}
