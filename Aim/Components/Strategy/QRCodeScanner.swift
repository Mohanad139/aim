import AVFoundation
import CodeScanner
import SwiftUI
import UIKit

private final class QRScannerCamera: ObservableObject {
  let device: AVCaptureDevice?
  let zoomRange: ClosedRange<Double>
  let zoomFactors: [Double]

  @Published private(set) var zoomFactor: Double

  var supportsZoom: Bool {
    zoomFactors.count > 1
  }

  init() {
    let device =
      AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
      ?? AVCaptureDevice.default(for: .video)
    let minimumZoomFactor = Double(device?.minAvailableVideoZoomFactor ?? 1)
    let deviceMaximumZoomFactor = Double(device?.maxAvailableVideoZoomFactor ?? 1)
    let maximumZoomFactor = max(minimumZoomFactor, min(deviceMaximumZoomFactor, 5))
    let zoomRange = minimumZoomFactor...maximumZoomFactor
    let standardZoomFactors = [1.0, 2.0, 5.0]
    let availableZoomFactors = standardZoomFactors.filter { zoomRange.contains($0) }
    let initialZoomFactor = availableZoomFactors.first ?? minimumZoomFactor

    self.device = device
    self.zoomRange = zoomRange
    self.zoomFactors =
      availableZoomFactors.isEmpty ? [initialZoomFactor] : availableZoomFactors
    self.zoomFactor = initialZoomFactor

    _ = applyZoomFactor(initialZoomFactor)
  }

  func setZoomFactor(_ zoomFactor: Double) {
    guard let device else { return }

    let clampedZoomFactor = min(
      max(zoomFactor, zoomRange.lowerBound),
      zoomRange.upperBound
    )

    if applyZoomFactor(clampedZoomFactor) {
      self.zoomFactor = clampedZoomFactor
    }
  }

  func cycleZoomFactor() {
    guard
      let currentIndex = zoomFactors.firstIndex(where: {
        abs($0 - zoomFactor) < 0.05
      })
    else {
      setZoomFactor(zoomFactors[0])
      return
    }

    let nextIndex = zoomFactors.index(after: currentIndex)
    setZoomFactor(nextIndex == zoomFactors.endIndex ? zoomFactors[0] : zoomFactors[nextIndex])
  }

  func formattedZoomFactor(_ zoomFactor: Double) -> String {
    String(format: "%.0fx", zoomFactor)
  }

  private func applyZoomFactor(_ zoomFactor: Double) -> Bool {
    guard let device else { return false }

    do {
      try device.lockForConfiguration()
      device.videoZoomFactor = CGFloat(zoomFactor)
      device.unlockForConfiguration()
      return true
    } catch {
      return false
    }
  }
}

struct LabeledCodeScannerView: View {
  let heading: String
  let subtitle: String
  let simulatedData: String?
  let onScanResult: (Result<ScanResult, ScanError>) -> Void

  @StateObject private var camera = QRScannerCamera()
  @State private var isShowingScanner = true
  @State private var errorMessage: String? = nil
  @State private var scanError: ScanError? = nil
  @State private var isTorchOn = false

  init(
    heading: String,
    subtitle: String,
    simulatedData: String? = nil,
    onScanResult: @escaping (Result<ScanResult, ScanError>) -> Void
  ) {
    self.heading = heading
    self.subtitle = subtitle
    self.simulatedData = simulatedData
    self.onScanResult = onScanResult
  }

  var body: some View {
    VStack(alignment: .leading) {
      HStack(spacing: 12) {
        AimGlyph(systemName: "qrcode", size: 40)
        Text(heading)
          .font(.aimDisplay(22))
          .foregroundStyle(AimPalette.cream)
      }
      Text(subtitle)
        .font(.subheadline)
        .foregroundStyle(AimPalette.muted)
        .padding(.bottom)

      if isShowingScanner {
        ZStack(alignment: .bottom) {
          CodeScannerView(
            codeTypes: [
              .aztec,
              .code128,
              .code39,
              .code39Mod43,
              .code93,
              .ean8,
              .ean13,
              .interleaved2of5,
              .itf14,
              .pdf417,
              .upce,
              .qr,
              .dataMatrix,
            ],
            showViewfinder: true,
            shouldVibrateOnSuccess: true,
            isTorchOn: isTorchOn,
            videoCaptureDevice: camera.device,
            completion: handleScanResult
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
          .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
              .strokeBorder(AimPalette.hairline, lineWidth: 1)
          )

          scannerControls
        }
        .padding(.vertical, 10)
      } else if let scanError = scanError {
        if case ScanError.permissionDenied = scanError {
          VStack(spacing: 16) {
            AimGlyph(systemName: "camera", size: 56)

            Text("Aim Needs the Camera")
              .font(.headline)
              .foregroundStyle(AimPalette.cream)

            Text("To scan QR codes, you need to grant camera access to Aim.")
              .font(.subheadline)
              .multilineTextAlignment(.center)
              .foregroundStyle(AimPalette.muted)
              .padding(.horizontal)

            SessionPrimaryButton(
              title: "Go to Settings",
              systemImage: "gearshape"
            ) {
              if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
              }
            }
            .padding(.horizontal, 24)
          }
          .frame(maxWidth: .infinity)
          .padding(.vertical, 30)
          .aimCard()
        } else {
          Text("Scan error: \(errorMessage ?? "Unknown error")")
            .foregroundColor(.red)
            .padding()
        }
      } else {

        Text("Scanner is paused or unavailable")
          .foregroundStyle(AimPalette.muted)
          .padding()
      }

      Spacer()
    }
    .padding()
    .aimBackground()
    .onAppear {
      isShowingScanner = true
      errorMessage = nil
      scanError = nil
      isTorchOn = false
    }
    .onDisappear {
      isShowingScanner = false
      scanError = nil
      isTorchOn = false
    }
  }

  private var scannerControls: some View {
    HStack {
      if camera.supportsZoom {
        Button {
          camera.cycleZoomFactor()
        } label: {
          Text(camera.formattedZoomFactor(camera.zoomFactor))
            .font(.caption.bold().monospacedDigit())
            .frame(width: 48, height: 48)
            .background(Color.black.opacity(0.6))
            .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Camera zoom")
        .accessibilityValue(camera.formattedZoomFactor(camera.zoomFactor))
        .accessibilityHint("Steps through zoom levels")
      }

      Spacer()

      Button(action: {
        isTorchOn.toggle()
      }) {
        Image(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.slash")
          .font(.system(size: 22))
          .frame(width: 48, height: 48)
          .background(Color.black.opacity(0.6))
          .clipShape(Circle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel(isTorchOn ? "Switch off the flashlight" : "Switch on the flashlight")
    }
    .foregroundStyle(.white)
    .frame(maxWidth: .infinity)
    .padding(16)
  }

  private func handleScanResult(_ result: Result<ScanResult, ScanError>) {
    switch result {
    case .success(let scanResult):
      isShowingScanner = false
      errorMessage = nil
      scanError = nil
      onScanResult(.success(scanResult))
    case .failure(let error):
      if case ScanError.permissionDenied = error {
        isShowingScanner = false
        errorMessage = error.localizedDescription
        scanError = error
      } else {
        isShowingScanner = false
        errorMessage = error.localizedDescription
        scanError = error
        onScanResult(.failure(error))
      }
    }
  }
}

#Preview {  // Using the #Preview macro
  LabeledCodeScannerView(
    heading: "Scan a Code",
    subtitle: "Hold the camera over a QR code.",
    simulatedData: "Sample QR payload for previews"  // For preview purposes
  ) { result in
    switch result {
    case .success(let result):
      print("Preview Scanned code: \(result.string)")
    case .failure(let error):
      print("Preview Scanning failed: \(error.localizedDescription)")
    }
  }
}
