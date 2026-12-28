import Perception
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI
import UIKit

/// 放在分页内容的背景里，只锁外层翻页手势，不影响页内的播放器、聊天和输入。
struct PagerLock16: UIViewRepresentable {
    let locked: Bool

    final class Anchor: UIView {
        var locked = false { didSet { apply() } }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard window != nil else { return }
            var node = superview
            while let view = node {
                if let scroll = view as? UIScrollView, scroll.isPagingEnabled || scroll is UICollectionView {
                    if scroll.isScrollEnabled == locked { scroll.isScrollEnabled = !locked }
                    return
                }
                node = view.superview
            }
        }
    }

    func makeUIView(context: Context) -> Anchor {
        let anchor = Anchor(frame: .zero)
        anchor.isUserInteractionEnabled = false
        return anchor
    }

    func updateUIView(_ view: Anchor, context: Context) { view.locked = locked }
}
