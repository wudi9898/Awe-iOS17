import Perception
// SPDX-License-Identifier: GPL-3.0-only
import AweCore
// Modified for iOS 17, 2026-12-28
import SwiftUI

/// 换一个城市看同城
struct CityPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        let locator = Locator.shared
        let found = text.isEmpty ? City.all : City.all.filter { $0.name.localizedStandardContains(text) || $0.province.localizedStandardContains(text) }
        NavigationStack {
            List {
                if text.isEmpty {
                    icon16("定位当前城市", systemImage: "location") { Task { await locator.locate() }; dismiss() }.listRowBackground(Color.clear)
                }
                ForEach(found) { c in
                    Button { locator.choose(c); dismiss() } label: {
                        HStack {
                            Text(c.name)
                            Text(c.province).foregroundStyle(.secondary)
                            Spacer()
                            if c == locator.city { Image(systemName: "checkmark").fontWeight(.semibold) }
                        }
                        .contentShape(Rectangle())
                    }
                    .listRowBackground(Color.clear)
                }
            }
            .buttonStyle(.plain)
            .listStyle(.plain)
            .overlay { if found.isEmpty { Empty16.search(text: text) } }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "城市或省份")
            .navigationTitle("选择城市")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .fraction(0.98)])
        .quietSheet()
    }
}

/// 还不知道在哪个城市
struct CityMissing: View {
    @State private var picks = false
    @Environment(\.openURL) private var openURL
    var body: some View { WithPerceptionTracking { trackedBody16 } }
    @ViewBuilder private var trackedBody16: some View {
        switch Locator.shared.state {
        case .idle, .locating: ProgressView().controlSize(.large)
        case .denied, .failed:
            let isDenied = Locator.shared.state == .denied
            Empty16 {
                Label(isDenied ? "没有定位权限" : "定位失败", systemImage: "location.slash")
            } actions: {
                Button("选择城市") { picks = true }.buttonStyle(.bordered).background(Color.clear.sheet(isPresented: $picks) { CityPicker() })
                Button(isDenied ? "打开设置" : "重新定位") {
                    if isDenied { openURL(URL(string: UIApplication.openSettingsURLString)!) } else { Task { await Locator.shared.locate() } }
                }
                .buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
    }
}
