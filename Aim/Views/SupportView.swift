import StoreKit
import SwiftUI

struct SupportView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.requestReview) private var requestReview
  @EnvironmentObject var themeManager: ThemeManager

  @State private var stampScale: CGFloat = 0.1
  @State private var stampRotation: Double = 0
  @State private var stampOpacity: Double = 0.0
  @State private var reticleFill: Double = 0

  var body: some View {
    NavigationStack {
      GeometryReader { geometry in
        ScrollView {
          supportContent
            .frame(maxWidth: 600)
            .frame(minHeight: max(0, geometry.size.height - 40))
            .frame(maxWidth: .infinity)
            .padding(20)
        }
        .scrollContentBackground(.hidden)
      }
      .aimBackground()
      .navigationTitle("Support")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Close", systemImage: "xmark") { dismiss() }
        }
      }
    }
  }

  private var supportContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      Spacer()

      ReticleMark(color: themeManager.themeColor, fill: reticleFill)
        .frame(width: 120, height: 120)
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityLabel("Aim")
        .scaleEffect(stampScale)
        .rotationEffect(.degrees(stampRotation))
        .opacity(stampOpacity)
        .onAppear {
          withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.6)) {
            stampScale = 1
            stampRotation = 45
            stampOpacity = 1
          }
          withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) {
            reticleFill = 1
          }
        }
        .padding(.bottom, 12)

      Text("We're here to help")
        .frame(maxWidth: .infinity, alignment: .leading)
        .font(.aimDisplay(24))
        .foregroundStyle(AimPalette.cream)
        .fadeInSlide(delay: 0.3)

      VStack(alignment: .leading, spacing: 16) {
        Text(
          "Stuck, lost your tag, or found a bug? Send an email and you'll hear back from \(AimInfo.ownerName), who builds Aim."
        )
        Text("For setup steps and common problems, the Help Center has quick answers.")
      }
      .font(.callout)
      .multilineTextAlignment(.leading)
      .foregroundStyle(AimPalette.muted)
      .frame(maxWidth: .infinity, alignment: .leading)
      .fadeInSlide(delay: 0.4)

      Spacer()

      VStack(spacing: 12) {
        ActionButton(
          title: "Email \(AimInfo.supportEmail)"
        ) {
          UIApplication.shared.open(AimInfo.supportMailURL())
        }

        NavigationLink {
          HelpCenterView()
        } label: {
          Text("Open Help Center")
            .font(.system(size: 17, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(AimPalette.inkRaised, in: Capsule())
            .overlay(Capsule().strokeBorder(AimPalette.hairline, lineWidth: 1))
            .foregroundStyle(AimPalette.cream)
        }

        Button("Enjoying Aim? Leave a review") {
          requestReview()
        }
        .font(.subheadline)
        .tint(themeManager.themeColor)
        .padding(.top, 4)
      }
      .fadeInSlide(delay: 0.6)
    }
  }
}

#Preview("Support") {
  SupportView()
    .environmentObject(ThemeManager.shared)
}

#Preview("Dark") {
  SupportView()
    .environmentObject(ThemeManager.shared)
    .preferredColorScheme(.dark)
}
