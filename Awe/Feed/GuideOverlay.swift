import Perception
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI

/// 第一次进来给一张手势提示：双指清屏、左右换频道。看过一次就不再出。
struct GuideOverlay: View {
    let done: () -> Void
    @State private var shown = false

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture { close() }
            VStack(alignment: .leading, spacing: 20) {
                Text("快速上手").font(.title3.weight(.semibold)).frame(maxWidth: .infinity, alignment: .center)
                row("arrow.up.left.and.arrow.down.right", "双指张开", "清屏，只看画面")
                row("arrow.left.and.right", "左右滑动", "切换频道")
                Button { close() } label: {
                    Text("知道了").font(.headline).foregroundStyle(.black)
                        .frame(maxWidth: .infinity).frame(height: 50)
                        .background(.white, in: .capsule)
                }
                .buttonStyle(.plain).padding(.top, 4)
            }
            .padding(24)
            .frame(width: 300)
            .aweMaterial(.regular, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .scaleEffect(shown ? 1 : 0.92)
            .opacity(shown ? 1 : 0)
        }
        .onAppear { withAnimation(.smooth16(duration: 0.3)) { shown = true } }
    }

    private func row(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: symbol).font(.system(size: 22, weight: .medium)).foregroundStyle(.white)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(.white)
                Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.65))
            }
        }
    }

    private func close() {
        withAnimation(.smooth16(duration: 0.25)) { shown = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { done() }
    }
}
