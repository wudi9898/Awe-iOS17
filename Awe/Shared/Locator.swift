// SPDX-License-Identifier: GPL-3.0-only
import AweCore
import CoreLocation
import Observation

/// 现在在哪个城市。只要城市名，坐标不存也不发出去；上次的城市记在本机，打开就有
@MainActor
@Observable
final class Locator {
    static let shared = Locator()
    enum State { case idle, locating, denied, failed }

    private(set) var city: City?
    private(set) var state: State = .idle
    /// 自己挑过城市就不再跟着定位变
    @ObservationIgnored private var isChosen: Bool
    @ObservationIgnored private var hasLocated = false
    private static let key = "nearby.city", chosenKey = "nearby.chosen"

    private init() {
        let d = UserDefaults.standard
        city = d.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(City.self, from: $0) }
        isChosen = d.bool(forKey: Self.chosenKey)
    }

    func choose(_ c: City) { isChosen = true; set(c) }

    /// 第一次打开同城时定位，之后每次启动对一次
    func locateIfNeeded() async { if !isChosen, !hasLocated { await locate() } }

    func locate() async {
        guard state != .locating else { return }
        state = .locating
        let manager = CLLocationManager()
        manager.requestWhenInUseAuthorization()
        defer { manager.stopUpdatingLocation() }
        for _ in 0..<120 {
            switch manager.authorizationStatus {
            case .denied, .restricted: state = .denied; return
            case .authorizedAlways, .authorizedWhenInUse:
                manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
                manager.startUpdatingLocation()
                if let loc = manager.location, loc.horizontalAccuracy >= 0, abs(loc.timestamp.timeIntervalSinceNow) < 300 {
                    guard let found = await Self.city(at: loc) else { state = .failed; return }
                    hasLocated = true; isChosen = false; set(found); return
                }
            default: break
            }
            do { try await Task.sleep(nanoseconds: 250_000_000) } catch { state = .idle; return }
        }
        state = .failed
    }

    private func set(_ c: City) {
        city = c
        state = .idle
        UserDefaults.standard.set(try? JSONEncoder().encode(c), forKey: Self.key)
        UserDefaults.standard.set(isChosen, forKey: Self.chosenKey)
    }

    private static func city(at l: CLLocation) async -> City? {
        guard let a = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "zh_CN")).first else { return nil }
        return a.locality.flatMap(City.init(named:)) ?? a.administrativeArea.flatMap(City.init(named:))
    }
}
