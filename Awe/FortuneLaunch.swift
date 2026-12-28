// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI

struct FortuneLaunch<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var showing = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if showing {
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    let scale = min(max(w / 1440, h / 2560), w / 1140, h / 1490)
                    ZStack {
                        Color(red: 0.49, green: 0.035, blue: 0.07)
                        Image("Fortune2027.jpg").resizable().scaledToFill()
                            .frame(width: w, height: h).clipped().blur(radius: 28)
                        Image("Fortune2027.jpg").resizable()
                            .frame(width: 1440 * scale, height: 2560 * scale)
                    }
                    .frame(width: w, height: h).clipped()
                    .contentShape(Rectangle()).onTapGesture { finish() }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("2027 发大财，奥利给")
                    .accessibilityHint("轻点跳过")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { finish() }
                }
                .ignoresSafeArea().statusBarHidden().zIndex(1)
                .transition(.opacity)
                .task {
                    do { try await Task.sleep(for: .seconds(2)) } catch { return }
                    finish()
                }
            } else { content() }
        }
    }
    private func finish() {
        guard showing else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { showing = false }
    }
}
