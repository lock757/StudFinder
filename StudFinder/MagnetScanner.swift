import CoreMotion
import Foundation

/// Reads the iPhone magnetometer and reports how far the field strength has
/// moved from a baseline taken in "clear" wall space. Nails and screws in a
/// stud are steel, so the field bumps up when the phone passes over them.
///
/// Field magnitude is used (not individual axes) so the reading does not
/// depend on how the phone is rotated.
final class MagnetScanner: ObservableObject {
    /// Smoothed field strength minus baseline, in microtesla (absolute value).
    @Published private(set) var delta: Double = 0
    /// Largest `delta` since the last reset.
    @Published private(set) var peak: Double = 0
    /// Current smoothed field strength in microtesla.
    @Published private(set) var field: Double = 0
    @Published private(set) var isCalibrating = false
    @Published private(set) var isAvailable = true

    private let motion = CMMotionManager()
    private let queue = OperationQueue()

    private var baseline: Double?
    private var calibrationSamples: [Double] = []
    private let calibrationCount = 45          // ~1.5 s at 30 Hz
    private var smoothed: Double?
    private let smoothing = 0.25               // 0..1, higher = faster/noisier

    func start() {
        guard motion.isDeviceMotionAvailable else {
            isAvailable = false
            return
        }
        motion.deviceMotionUpdateInterval = 1.0 / 30.0
        // Device motion gives a bias-corrected magnetic field; the raw
        // magnetometer does not. The arbitrary-corrected frame does not need
        // a compass heading fix.
        motion.startDeviceMotionUpdates(using: .xArbitraryCorrectedZVertical, to: queue) { [weak self] data, _ in
            guard let self, let data else { return }
            // Uncalibrated device-motion magnetic fields are reported as zeros.
            // Drop those samples so the baseline is never averaged from them.
            guard data.magneticField.accuracy != .uncalibrated else { return }
            let f = data.magneticField.field
            let magnitude = (f.x * f.x + f.y * f.y + f.z * f.z).squareRoot()
            DispatchQueue.main.async { self.ingest(magnitude) }
        }
        recalibrate()
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
    }

    /// Take a new baseline. Hold the phone still against bare wall, away from
    /// studs, metal, and magnets, while this runs.
    func recalibrate() {
        baseline = nil
        calibrationSamples = []
        smoothed = nil
        delta = 0
        peak = 0
        isCalibrating = true
    }

    func resetPeak() {
        peak = 0
    }

    private func ingest(_ magnitude: Double) {
        if isCalibrating {
            calibrationSamples.append(magnitude)
            if calibrationSamples.count >= calibrationCount {
                baseline = calibrationSamples.reduce(0, +) / Double(calibrationSamples.count)
                smoothed = baseline
                isCalibrating = false
            }
            return
        }
        guard let baseline else { return }
        let s = smoothed.map { $0 + smoothing * (magnitude - $0) } ?? magnitude
        smoothed = s
        field = s
        delta = abs(s - baseline)
        peak = max(peak, delta)
    }
}
