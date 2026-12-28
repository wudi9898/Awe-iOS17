import Perception
// SPDX-License-Identifier: GPL-3.0-only
import SwiftUI

/// 全局方向控制。平时只竖屏（流不乱转）；遇到横屏视频时放开横屏，用户转手机就能进横屏；
/// 点「全屏观看」则不管竖屏锁定都强制转到横屏。
@MainActor
@Perceptible
final class Orientation {
    static let shared = Orientation()
    private init() {}

    private(set) var mask: UIInterfaceOrientationMask = .portrait

    private var scene: UIWindowScene? {
        UIApplication.shared.connectedScenes.first { $0.activationState == .foregroundActive } as? UIWindowScene
            ?? UIApplication.shared.connectedScenes.first as? UIWindowScene
    }

    private func apply() {
        guard let scene else { return }
        scene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
    }

    /// 当前视频是不是横屏：横屏就放开横屏（转手机能进），竖屏就只竖屏
    func allowLandscape(_ on: Bool) {
        let want: UIInterfaceOrientationMask = on ? [.portrait, .landscapeLeft, .landscapeRight] : .portrait
        guard want != mask else { return }
        mask = want
        apply()
    }

    /// 全屏观看：竖屏锁定也强制转到横屏
    func forceLandscape() {
        mask = [.portrait, .landscapeLeft, .landscapeRight]
        apply()
        scene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { _ in }
    }

    /// 退出全屏：转回竖屏
    func backToPortrait() {
        mask = .portrait
        scene?.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) { _ in }
        apply()
    }
}

/// 只为了把 supportedInterfaceOrientations 交给 Orientation
final class AweAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        MainActor.assumeIsolated {
            // 只在直板/折叠 iPhone 上管方向；iPad 等保持系统默认，不被锁竖屏
            UIDevice.current.userInterfaceIdiom == .phone ? Orientation.shared.mask : .all
        }
    }
}
