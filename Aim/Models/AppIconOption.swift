enum AppIconOption: String, CaseIterable, Identifiable {
  case defaultIcon
  case blue
  case mono
  case pop
  case dark

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .defaultIcon: "Default"
    case .blue: "Blue"
    case .mono: "Mono"
    case .pop: "Pop"
    case .dark: "Dark"
    }
  }

  var alternateIconName: String? {
    switch self {
    case .defaultIcon: nil
    case .blue: "aim-icon-blue"
    case .mono: "aim-icon-mono"
    case .pop: "aim-icon-pop"
    case .dark: "aim-icon-dark"
    }
  }

  var previewAssetName: String {
    switch self {
    case .defaultIcon: "AppIconDefaultPreview"
    case .blue: "AppIconBluePreview"
    case .mono: "AppIconMonoPreview"
    case .pop: "AppIconPopPreview"
    case .dark: "AppIconDarkPreview"
    }
  }

  var liveActivityAssetName: String {
    switch self {
    case .defaultIcon: "AimStickerLogo"
    case .blue: "LiveActivityAppIconBlue"
    case .mono: "LiveActivityAppIconMono"
    case .pop: "LiveActivityAppIconPop"
    case .dark: "LiveActivityAppIconDark"
    }
  }
}
