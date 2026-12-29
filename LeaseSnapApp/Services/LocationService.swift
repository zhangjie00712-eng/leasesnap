import CoreLocation
import Foundation

struct CapturedLocation {
    let latitude: Double
    let longitude: Double
    let addressLabel: String?
}

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>? = nil
    private let geocoder = CLGeocoder()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func captureCurrentLocation(timeoutSeconds: TimeInterval = 2.5) async -> CapturedLocation? {
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
            try? await Task.sleep(nanoseconds: 600_000_000)
        }
        let updated = manager.authorizationStatus
        guard updated == .authorizedWhenInUse || updated == .authorizedAlways else {
            return nil
        }

        let location = await requestSingleLocation(timeout: timeoutSeconds)
        guard let loc = location else { return nil }

        var label: String? = nil
        if let placemarks = try? await geocoder.reverseGeocodeLocation(loc), let pm = placemarks.first {
            let parts = [pm.subThoroughfare, pm.thoroughfare, pm.locality].compactMap { $0 }
            if !parts.isEmpty {
                label = parts.joined(separator: " ")
            }
        }
        return CapturedLocation(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude, addressLabel: label)
    }

    private func requestSingleLocation(timeout: TimeInterval) async -> CLLocation? {
        await withCheckedContinuation { cont in
            self.continuation = cont
            manager.requestLocation()
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                if let active = self?.continuation {
                    self?.continuation = nil
                    active.resume(returning: self?.manager.location)
                }
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            guard let active = continuation else { return }
            continuation = nil
            active.resume(returning: locations.last)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            guard let active = continuation else { return }
            continuation = nil
            active.resume(returning: nil)
        }
    }
}
