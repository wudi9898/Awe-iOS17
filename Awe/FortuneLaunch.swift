import Perception
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI

struct FortuneLaunch<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var showing = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        ZStack {
            if showing {
                GeometryReader { geo in
                    WithPerceptionTracking {
                    let w = geo.size.width, h = geo.size.height
                    let scale = min(max(w / 1440, h / 2560), w / 1140, h / 1490)
                    ZStack {
                        Color(red: 0.49, green: 0.035, blue: 0.07)
                        Text(verbatim: "2027\n发大财，\n奥利给")
                            .font(.system(size: min(w * 0.18, h * 0.16), weight: .heavy))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Color(red: 1, green: 0.85, blue: 0.45))
                        if let path = Bundle.main.path(forResource: "Fortune2027", ofType: "jpg"),
                           let poster = UIImage(contentsOfFile: path) {
                            Image(uiImage: poster).resizable()
                                .frame(width: 1440 * scale, height: 2560 * scale)
                        }
                    }
                    .frame(width: w, height: h).clipped()
                    .contentShape(Rectangle()).onTapGesture { finish() }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("2027 发大财，奥利给")
                    .accessibilityHint("轻点跳过")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { finish() }
                    }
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
