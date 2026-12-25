import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var scanner = MagnetScanner()

    /// Delta (µT) at which we call it a hit.
    private let hitThreshold = 6.0
    /// Delta (µT) that fills the bar.
    private let fullScale = 40.0

    private let haptic = UIImpactFeedbackGenerator(style: .medium)
    @State private var lastTick = Date.distantPast
    @State private var showFigureEightHint = false

    private var isHit: Bool { scanner.delta >= hitThreshold }

    var body: some View {
        VStack(spacing: 24) {
            Text("Stud Finder")
                .font(.largeTitle.bold())

            if !scanner.isAvailable {
                Text("This device has no magnetometer.")
                    .foregroundStyle(.red)
            } else if scanner.isCalibrating {
                ProgressView()
                Text("Calibrating — hold still against bare wall")
                    .multilineTextAlignment(.center)
                if showFigureEightHint {
                    Text("If this is taking a while, move the phone in a figure 8.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            } else {
                Text(isHit ? "METAL DETECTED" : "Scanning…")
                    .font(.title2.bold())
                    .foregroundStyle(isHit ? .green : .secondary)

                Text(String(format: "%.1f µT", scanner.delta))
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .monospacedDigit()

                ProgressView(value: min(scanner.delta, fullScale), total: fullScale)
                    .tint(isHit ? .green : .blue)
                    .scaleEffect(x: 1, y: 3)
                    .padding(.horizontal)

                Text(String(format: "Peak %.1f µT   Field %.1f µT", scanner.peak, scanner.field))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Spacer()

            Text("Calibrate on bare wall, then slide the phone slowly across the surface. Readings jump at nails and screws, which mark a stud. This finds metal fasteners, not wood — confirm with a test nail or a dedicated stud finder before drilling near wiring or pipes.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack {
                Button("Recalibrate") { scanner.recalibrate() }
                    .buttonStyle(.borderedProminent)
                Button("Reset peak") { scanner.resetPeak() }
                    .buttonStyle(.bordered)
            }
        }
        .padding()
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            scanner.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            scanner.stop()
        }
        .onChange(of: scanner.delta) { _ in
            guard isHit, Date().timeIntervalSince(lastTick) > 0.15 else { return }
            lastTick = Date()
            haptic.impactOccurred()
        }
        .task(id: scanner.isCalibrating) {
            showFigureEightHint = false
            guard scanner.isCalibrating else { return }
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if scanner.isCalibrating {
                showFigureEightHint = true
            }
        }
    }
}
