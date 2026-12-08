//
//  ShieldConfigurationExtension.swift
//  AimShieldConfig
//
//

import ManagedSettings
import ManagedSettingsUI
import SwiftUI
import UIKit

// Override the functions below to customize the shields used in various situations.
// The system provides a default appearance for any methods that your subclass doesn't override.
// Make sure that your class name matches the NSExtensionPrincipalClass in your Info.plist.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
  override func configuration(shielding application: Application) -> ShieldConfiguration {
    if let softUnblockConfiguration = softUnblockConfiguration(for: application, in: nil) {
      return softUnblockConfiguration
    }

    return createCustomShieldConfiguration(
      for: .app, title: application.localizedDisplayName ?? "App")
  }

  override func configuration(shielding application: Application, in category: ActivityCategory)
    -> ShieldConfiguration
  {
    if let softUnblockConfiguration = softUnblockConfiguration(for: application, in: category) {
      return softUnblockConfiguration
    }

    return createCustomShieldConfiguration(
      for: .app, title: application.localizedDisplayName ?? "App")
  }

  override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
    return createCustomShieldConfiguration(for: .website, title: webDomain.domain ?? "Website")
  }

  override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory)
    -> ShieldConfiguration
  {
    return createCustomShieldConfiguration(for: .website, title: webDomain.domain ?? "Website")
  }

  private func createCustomShieldConfiguration(for type: BlockedContentType, title: String)
    -> ShieldConfiguration
  {
    let randomMessage = getFunBlockMessage(for: type, title: title)

    return ShieldConfiguration(
      backgroundBlurStyle: nil,
      backgroundColor: ShieldPalette.ink,
      icon: makeReticleIcon(),
      title: ShieldConfiguration.Label(
        text: randomMessage.title,
        color: ShieldPalette.cream
      ),
      subtitle: ShieldConfiguration.Label(
        text: randomMessage.subtitle,
        color: ShieldPalette.muted
      ),
      primaryButtonLabel: ShieldConfiguration.Label(
        text: randomMessage.buttonText,
        color: ShieldPalette.onAccent
      ),
      primaryButtonBackgroundColor: UIColor(ThemeManager.shared.themeColor),
      secondaryButtonLabel: nil
    )
  }

  private func softUnblockConfiguration(
    for application: Application,
    in category: ActivityCategory?
  ) -> ShieldConfiguration? {
    guard let session = SoftUnblockGrantStore.activeSession,
      let snapshot = SharedData.snapshot(for: session.profileId.uuidString),
      let presentation = softUnblockPresentation(
        for: application,
        in: category,
        profile: snapshot
      ),
      !SoftUnblockGrantStore.hasActiveGrant(
        for: presentation.resource,
        profileId: session.profileId
      )
    else {
      return nil
    }

    let configuration = SoftUnblockStrategyData.decode(snapshot.strategyData)
    guard session.remainingUnblockCount > 0 else {
      return exhaustedSoftUnblockConfiguration(session: session)
    }

    let accessMinutes = configuration.accessDurationInMinutes
    let buttonText = "Allow \(accessMinutes) min"
    let randomMessage = getFunBlockMessage(
      for: .app,
      title: application.localizedDisplayName ?? presentation.resourceName
    )
    var allowanceLines = [
      "\(presentation.resourceName): \(session.remainingUnblockCount) of \(session.maximumUnblockCount) left",
      breakAllowanceIndicator(for: session),
    ]
    if let resetDescription = allowanceResetDescription(for: session) {
      allowanceLines.append(resetDescription)
    }
    let subtitle = [randomMessage.subtitle, allowanceLines.joined(separator: "\n")]
      .joined(separator: "\n\n")

    return ShieldConfiguration(
      backgroundBlurStyle: nil,
      backgroundColor: ShieldPalette.ink,
      icon: makeReticleIcon(),
      title: ShieldConfiguration.Label(
        text: randomMessage.title,
        color: ShieldPalette.cream
      ),
      subtitle: ShieldConfiguration.Label(
        text: subtitle,
        color: ShieldPalette.muted
      ),
      primaryButtonLabel: ShieldConfiguration.Label(
        text: buttonText,
        color: ShieldPalette.onAccent
      ),
      primaryButtonBackgroundColor: UIColor(ThemeManager.shared.themeColor),
      secondaryButtonLabel: ShieldConfiguration.Label(
        text: "Back",
        color: ShieldPalette.cream
      )
    )
  }

  private func exhaustedSoftUnblockConfiguration(
    session: SoftUnblockSessionState
  ) -> ShieldConfiguration {
    let usageText =
      session.maximumUnblockCount == 1
      ? "Your one open for this session is spent."
      : "All \(session.maximumUnblockCount) opens for this session are spent."
    let subtitle = [usageText, allowanceResetDescription(for: session)]
      .compactMap { $0 }
      .joined(separator: " ")

    return ShieldConfiguration(
      backgroundBlurStyle: nil,
      backgroundColor: ShieldPalette.ink,
      icon: makeReticleIcon(),
      title: ShieldConfiguration.Label(
        text: "Opens used up",
        color: ShieldPalette.cream
      ),
      subtitle: ShieldConfiguration.Label(
        text: subtitle,
        color: ShieldPalette.muted
      ),
      primaryButtonLabel: ShieldConfiguration.Label(
        text: "Back",
        color: ShieldPalette.onAccent
      ),
      primaryButtonBackgroundColor: UIColor(ThemeManager.shared.themeColor),
      secondaryButtonLabel: nil
    )
  }

  private func allowanceResetDescription(for session: SoftUnblockSessionState) -> String? {
    guard session.allowanceResetIntervalInHours != nil,
      let nextAllowanceResetAt = session.nextAllowanceResetAt
    else {
      return nil
    }

    let remainingMinutes = max(
      Int(ceil(nextAllowanceResetAt.timeIntervalSinceNow / 60)),
      1
    )
    if remainingMinutes >= 60 {
      return "Refills in \(remainingMinutes / 60)h"
    }
    return "Refills in \(remainingMinutes)m"
  }

  private func breakAllowanceIndicator(for session: SoftUnblockSessionState) -> String {
    let availableBreaks = Array(
      repeating: "●",
      count: session.remainingUnblockCount
    )
    let usedBreaks = Array(
      repeating: "○",
      count: session.maximumUnblockCount - session.remainingUnblockCount
    )
    return (availableBreaks + usedBreaks).joined(separator: "  ")
  }

  private func softUnblockPresentation(
    for application: Application,
    in category: ActivityCategory?,
    profile: SharedData.ProfileSnapshot
  ) -> (resource: SoftUnblockResource, resourceName: String)? {
    if let categoryToken = category?.token {
      guard !profile.enableAllowMode else { return nil }

      let categoryName = category?.localizedDisplayName ?? "these apps"
      return (
        resource: .category(categoryToken),
        resourceName: categoryName
      )
    }

    guard let applicationToken = application.token else { return nil }
    let applicationName = application.localizedDisplayName ?? "this app"
    return (
      resource: .application(applicationToken),
      resourceName: applicationName
    )
  }

  private func getFunBlockMessage(for _: BlockedContentType, title: String) -> (
    emoji: String, title: String, subtitle: String, buttonText: String
  ) {
    typealias FunMessage = (emoji: String, title: String, subtitle: String, buttonText: String)

    // Curated message "bundles" where the emoji and copy are designed to match.
    // This keeps things fun without feeling chaotic or mismatched.
    let messages: [FunMessage] = [
      ("📵", "Hold that thought", "\(title) will keep. You decide when your time goes there.", "Back"),
      ("🧠", "Quick check", "Did you mean to open \(title), or did your thumb get there first?", "Return"),
      (
        "🎯", "Eyes forward", "Take one small step on your goal. Then think about \(title).",
        "Continue"
      ),
      (
        "⏳", "Two minutes first", "Wrap up the next small thing. \(title) isn’t going anywhere.",
        "Keep going"
      ),
      ("🛡️", "Guard on", "Your attention is covered. Keep at it.", "Onward"),
      ("🔒", "Aimed", "The block ends soon. The progress you make stays.", "Stay here"),
      ("🧱", "Your call", "You set this up earlier. Now you’re keeping your word.", "Back"),
      ("✨", "Getting stronger", "Every skip trains your attention a little more.", "Nice"),
      ("🫶", "Easy now", "Nothing to feel bad about. Just a soft turn back to your aim.", "Got it"),
      (
        "🌐", "Off course", "\(title) isn’t on the plan for now.", "Return"
      ),
      (
        "🕸️", "Rabbit hole", "One tap tends to become twenty. Skip this one.", "Back"
      ),
      ("🛡️", "Holding steady", "Your attention stays where you pointed it.", "Got it"),
      ("🔒", "Short pause", "A brief block now for something that lasts.", "Return"),
      (
        "🎯", "Finish first", "Shut this side road. Do the work. Return later if you still want to.",
        "To the work"
      ),
      (
        "⏳", "Mind the clock", "Five minutes here often turns into an hour. Keep moving.",
        "Keep moving"
      ),
      ("📵", "All quiet", "Nothing important is waiting for you in there.", "Back"),
      ("✨", "Small wins", "Little choices like this one stack up quickly.", "Continue"),
    ]
    guard !messages.isEmpty else { return ("🧠", "Quick pause", "Later, not now.", "Back") }

    let comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
    let dayKey =
      (comps.year ?? 0) * 10_000
      + (comps.month ?? 0) * 100
      + (comps.day ?? 0)

    let seed = Int(stableSeed(for: title) % UInt64(Int.max)) ^ dayKey
    let idx = abs(seed) % messages.count

    return messages[idx]
  }

  private func stableSeed(for title: String) -> UInt64 {
    // FNV-1a 64-bit over unicode scalars (deterministic across runs/devices).
    var hash: UInt64 = 14_695_981_039_346_656_037
    for scalar in title.unicodeScalars {
      hash ^= UInt64(scalar.value)
      hash &*= 1_099_511_628_211
    }
    return hash
  }

  /// The Aim reticle in the theme color: four arcs with gaps on the axes and a center dot.
  /// Geometry from the logo: radius 330, stroke 84, gap 120, dot radius 120 on a 744 canvas.
  private func makeReticleIcon(size: CGFloat = 96) -> UIImage {
    let color = UIColor(ThemeManager.shared.themeColor)
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
    return renderer.image { context in
      let scale = size / 744
      let center = CGPoint(x: size / 2, y: size / 2)
      let radius = 330 * scale
      let halfGap = (120.0 / 330.0) / 2
      let sweep = .pi / 2 - 2 * halfGap

      let arcs = UIBezierPath()
      for quadrant in 0..<4 {
        let start = CGFloat(quadrant) * .pi / 2 + halfGap - .pi / 2
        arcs.move(to: CGPoint(x: center.x + radius * cos(start), y: center.y + radius * sin(start)))
        arcs.addArc(
          withCenter: center, radius: radius, startAngle: start, endAngle: start + sweep,
          clockwise: true)
      }
      arcs.lineWidth = 84 * scale
      arcs.lineCapStyle = .round
      color.setStroke()
      arcs.stroke()

      let dotRadius = 120 * scale
      color.setFill()
      context.cgContext.fillEllipse(
        in: CGRect(
          x: center.x - dotRadius, y: center.y - dotRadius,
          width: dotRadius * 2, height: dotRadius * 2))
    }
  }
}

/// The shield extension can't see the app's AimDesign.swift, so it keeps the palette it needs.
private enum ShieldPalette {
  private static let dark = UIColor(red: 0x14 / 255, green: 0x11 / 255, blue: 0x0F / 255, alpha: 1)
  private static let light = UIColor(red: 0xFB / 255, green: 0xF6 / 255, blue: 0xEF / 255, alpha: 1)
  static let ink = UIColor { $0.userInterfaceStyle == .dark ? dark : light }
  static let cream = UIColor { $0.userInterfaceStyle == .dark ? light : dark }
  static let muted = UIColor { $0.userInterfaceStyle == .dark
    ? light.withAlphaComponent(0.56) : dark.withAlphaComponent(0.6) }
  static let onAccent = dark
}

enum BlockedContentType {
  case app
  case website
}
