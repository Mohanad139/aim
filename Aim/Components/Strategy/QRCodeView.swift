import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

struct QRCodeView: View {
  @EnvironmentObject var themeManager: ThemeManager
  @Environment(\.dismiss) private var dismiss

  let url: String
  let profileName: String
  @State private var qrCodeImage: UIImage? = nil

  var body: some View {
    NavigationView {
      VStack(spacing: 30) {
        // Profile name heading
        Text(profileName)
          .font(.aimDisplay(26))
          .foregroundStyle(AimPalette.cream)
          .multilineTextAlignment(.center)
          .padding(.top)

        // QR Code
        if let qrCodeImage {
          Image(uiImage: qrCodeImage)
            .interpolation(.none)
            .resizable()
            .scaledToFit()
            .frame(width: 250, height: 250)
            .padding(16)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        } else {
          ProgressView()
            .frame(width: 282, height: 282)
            .aimCard(padding: 0)
        }

        // Description text
        Text("Scan this code any time, even with Aim closed, to start or stop this profile")
          .font(.body)
          .multilineTextAlignment(.center)
          .foregroundStyle(AimPalette.muted)
          .padding(.horizontal)
          .fixedSize(horizontal: false, vertical: true)

        // Share button using ShareLink
        if let qrCodeImage {
          ShareLink(
            item: Image(uiImage: qrCodeImage),
            preview: SharePreview(
              profileName,
              image: Image(uiImage: qrCodeImage)
            )
          ) {
            HStack {
              Image(systemName: "square.and.arrow.up")
              Text("Share this code")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
              themeManager.themeColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .foregroundStyle(AimPalette.onAccent)
          }
          .padding(.horizontal)
        }
      }
      .padding()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .aimBackground()
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark")
              .foregroundStyle(AimPalette.cream)
          }
        }
      }
      .onAppear {
        generateQRCode(from: url)
      }
    }
  }

  private func generateQRCode(from string: String) {
    // Create the QR code filter
    let context = CIContext()
    let filter = CIFilter.qrCodeGenerator()

    // Set the input message
    let data = Data(string.utf8)
    filter.setValue(data, forKey: "inputMessage")
    filter.setValue("M", forKey: "inputCorrectionLevel")

    // Get the output image
    if let outputImage = filter.outputImage {
      // Scale the image
      let transform = CGAffineTransform(scaleX: 10, y: 10)
      let scaledImage = outputImage.transformed(by: transform)

      // Convert to UIImage
      if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
        self.qrCodeImage = UIImage(cgImage: cgImage)
      }
    }
  }
}
