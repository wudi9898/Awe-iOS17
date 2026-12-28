import Perception
// SPDX-License-Identifier: GPL-3.0-only
// Modified for iOS 17, 2026-12-28
import SwiftUI

/// 半折时折痕把屏幕分成的两块。坐标从屏幕左上角算起，已经让开折痕本身
struct Fold: Equatable {
    /// 上下两块：立在桌上，像笔记本。左右两块：像翻开的书
    let isTabletop: Bool
    let first: CGRect
    let second: CGRect
}

extension GeometryProxy {
    /// 没有折痕、完全展开、合上时都是空
    var fold: Fold? {
        nil
    }
}
