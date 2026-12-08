import Foundation
import UIKit

/// Owner, support and store details shown in Settings, Support and the Help Center.
enum AimInfo {
  static let ownerName = "Mohanad Bahammam"
  static let supportEmail = "mohanad.aim26@gmail.com"
  static let copyrightYear = "2026"
  static let repoURL = URL(string: "https://github.com/Mohanad139/aim")!

  static var appVersion: String {
    let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    return "\(version) (\(build))"
  }

  /// mailto: link with the app version, iOS version and device prefilled.
  static func supportMailURL(subject: String = "Aim support") -> URL {
    let body = """


      ---
      Aim \(appVersion)
      iOS \(UIDevice.current.systemVersion), \(deviceModel)
      """
    var parts = URLComponents()
    parts.scheme = "mailto"
    parts.path = supportEmail
    parts.queryItems = [
      URLQueryItem(name: "subject", value: subject),
      URLQueryItem(name: "body", value: body),
    ]
    return parts.url ?? URL(string: "mailto:\(supportEmail)")!
  }

  private static var deviceModel: String {
    var info = utsname()
    uname(&info)
    let mirror = Mirror(reflecting: info.machine)
    return mirror.children.reduce(into: "") { result, element in
      guard let value = element.value as? Int8, value != 0 else { return }
      result.append(Character(UnicodeScalar(UInt8(value))))
    }
  }
}

/// NFC tag stores, picked by the user's country so links open the local site.
struct TagStore: Identifiable {
  let id: String
  let name: String
  let detail: String
  let url: URL
}

enum TagStores {
  static let searchTerm = "NTAG215 NFC sticker"

  /// Uses the device region (Settings > General > Language & Region).
  static func available(region: String? = Locale.current.region?.identifier) -> [TagStore] {
    let country = (region ?? "US").uppercased()
    var stores: [TagStore] = []
    if let noon = noon(country) { stores.append(noon) }
    if let temu = temu(country) { stores.append(temu) }
    if let ali = aliExpress(country) { stores.append(ali) }
    return stores
  }

  private static var query: String {
    searchTerm.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? searchTerm
  }

  /// Noon sells in Saudi Arabia, the UAE and Egypt only.
  static func noon(_ country: String) -> TagStore? {
    let sites = ["SA": "saudi", "AE": "uae", "EG": "egypt"]
    guard let site = sites[country] else { return nil }
    let arabic = Locale.preferredLanguages.first?.hasPrefix("ar") == true
    let lang = arabic ? "ar" : "en"
    return TagStore(
      id: "noon", name: "Noon", detail: "Fast local delivery",
      url: URL(string: "https://www.noon.com/\(site)-\(lang)/search/?q=\(query)")!)
  }

  /// Temu serves each country from its own path (temu.com/ca/, temu.com/uk/ ...); the US site has none.
  static func temu(_ country: String) -> TagStore? {
    let unavailable: Set<String> = ["CN", "IN", "ID", "VN", "PK", "BD"]
    guard !unavailable.contains(country) else { return nil }
    let path: String
    switch country {
    case "US": path = ""
    case "GB": path = "uk/"
    default: path = "\(country.lowercased())/"
    }
    return TagStore(
      id: "temu", name: "Temu", detail: "Low price, slower shipping",
      url: URL(string: "https://www.temu.com/\(path)search_result.html?search_key=\(query)")!)
  }

  /// AliExpress localises by country; shipCountry makes results ship to the user.
  static func aliExpress(_ country: String) -> TagStore? {
    guard country != "CN" else { return nil }
    let host = country == "US" ? "www.aliexpress.us" : "www.aliexpress.com"
    let slug = searchTerm.lowercased().replacingOccurrences(of: " ", with: "-")
    return TagStore(
      id: "aliexpress", name: "AliExpress", detail: "Cheapest in bulk",
      url: URL(string: "https://\(host)/w/wholesale-\(slug).html?shipCountry=\(country.lowercased())")!)
  }
}
