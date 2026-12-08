import XCTest

/// End-to-end walkthrough on the simulator. Screen Time authorization and NFC are
/// unavailable in the simulator, so blocking itself is covered on a real device only.
/// Run with a fresh install: `xcrun simctl uninstall booted com.mohanad139.aim` first.
/// Set TEST_RUNNER_E2E_OUT=<dir> to also write each step's screenshot there.
final class AimE2ETests: XCTestCase {
  var app: XCUIApplication!
  let outDir = ProcessInfo.processInfo.environment["E2E_OUT"]

  override func setUp() {
    continueAfterFailure = false
    app = XCUIApplication()
  }

  func snap(_ name: String) {
    let shot = XCUIScreen.main.screenshot()
    let att = XCTAttachment(screenshot: shot)
    att.name = name
    att.lifetime = .keepAlways
    add(att)
    if let outDir {
      try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(outDir)/\(name).png"))
    }
  }

  func dumpButtons(_ tag: String) {
    guard let outDir else { return }
    let labels = app.buttons.allElementsBoundByIndex.map { "\($0.label)|\($0.identifier)" }
    try? labels.joined(separator: "\n").write(
      toFile: "\(outDir)/\(tag)-buttons.txt", atomically: true, encoding: .utf8)
  }

  func waitAndTap(_ e: XCUIElement, _ what: String, timeout: TimeInterval = 5) {
    XCTAssertTrue(e.waitForExistence(timeout: timeout), "\(what) not found")
    e.tap()
  }

  func launch(intro: Bool) {
    app.launchArguments += ["-showIntroScreen", intro ? "YES" : "NO"]
    app.launch()
  }

  // MARK: - Onboarding

  func test1Onboarding() {
    launch(intro: true)
    XCTAssertTrue(app.staticTexts["Welcome to Aim"].waitForExistence(timeout: 5))
    snap("01-welcome")
    app.buttons["Continue"].tap()
    XCTAssertTrue(app.staticTexts["What Aim Can Do"].waitForExistence(timeout: 5))
    snap("02-features")
    app.buttons["Continue"].tap()
    XCTAssertTrue(app.staticTexts["Almost There"].waitForExistence(timeout: 5))
    snap("03-permissions")
    app.buttons["Continue"].tap()
    // Newer simulators show the real Screen Time prompt; decline it so the app surfaces its error.
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let deny = springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Don'")).firstMatch
    if deny.waitForExistence(timeout: 5) { deny.tap() }
    let failed = app.staticTexts["Couldn't Get Screen Time Access"]
    XCTAssertTrue(failed.waitForExistence(timeout: 10))
    snap("04-auth-error")
    app.buttons["OK"].tap()
    XCTAssertFalse(failed.exists)
  }

  // MARK: - Profile, session, settings

  func createProfile(_ name: String, strategy: String) {
    waitAndTap(app.buttons["Set up a profile step by step"], "Guided setup")
    let field = app.textFields.firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.tap()
    field.typeText(name)
    snap("10-name")
    app.buttons["Next"].tap()
    waitAndTap(app.buttons["Pick a Strategy"], "Pick a Strategy")
    waitAndTap(app.buttons[strategy], "strategy \(strategy)")
    waitAndTap(app.buttons["Go with this one"], "Go with this one")
    snap("11-strategy")
    for _ in 0..<12 {
      let create = app.buttons["Save Profile"]
      if create.exists && create.isHittable { break }
      app.buttons["Next"].tap()
      usleep(600_000)
    }
    XCTAssertTrue(app.staticTexts["Check it over"].waitForExistence(timeout: 3))
    XCTAssertTrue(app.staticTexts[name].exists)
    snap("12-review")
    app.buttons["Save Profile"].tap()
    XCTAssertTrue(app.buttons["Edit profile \(name)"].waitForExistence(timeout: 5), "profile not on home")
    snap("13-home-with-profile")
  }

  func test2ProfileSessionSettings() {
    launch(intro: false)
    let name = "Manual Focus"
    createProfile(name, strategy: "Manual")

    // Start a manual session
    waitAndTap(app.buttons["Choose a profile to start"], "Choose a profile to start")
    waitAndTap(app.buttons["Start the chosen profile"], "Start the chosen profile")
    let active = app.buttons["\(name) is running"]
    XCTAssertTrue(active.waitForExistence(timeout: 5), "session did not start")
    XCTAssertTrue(app.staticTexts["LOCKED IN"].exists)
    sleep(2)
    snap("20-session-active")

    // Open the session and stop it
    active.tap()
    waitAndTap(app.buttons["Stop"], "Stop")
    XCTAssertTrue(app.buttons["Choose a profile to start"].waitForExistence(timeout: 5), "session did not stop")
    XCTAssertFalse(app.buttons["\(name) is running"].exists)
    snap("21-session-stopped")

    // Settings: theme, icon, licenses
    waitAndTap(app.buttons["Settings"], "Settings")
    XCTAssertTrue(app.buttons["Theme Color, Aim Orange"].waitForExistence(timeout: 5))
    snap("30-settings")

    // Appearance switch must repaint the open Settings sheet.
    app.buttons["Light"].tap()
    sleep(1)
    XCTAssertGreaterThan(edgeBrightness(), 0.8, "Settings stayed dark after choosing Light")
    app.buttons["Dark"].tap()
    sleep(1)
    XCTAssertLessThan(edgeBrightness(), 0.2, "Settings stayed light after choosing Dark")
    app.buttons["Match iPhone"].tap()
    app.buttons["Theme Color, Aim Orange"].tap()
    sleep(1)
    snap("31-theme-picker")
    dumpButtons("31-theme-picker")
    let blue = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Ocean Blue'")).firstMatch
    if blue.waitForExistence(timeout: 3) {
      blue.tap()
    } else {
      app.staticTexts["Ocean Blue"].tap()
    }
    sleep(1)
    if !app.buttons["Theme Color, Ocean Blue"].exists, app.navigationBars.buttons.firstMatch.exists {
      app.navigationBars.buttons.firstMatch.tap()
      sleep(1)
    }
    XCTAssertTrue(app.buttons["Theme Color, Ocean Blue"].waitForExistence(timeout: 3), "theme not applied")
    snap("32-theme-blue")

    app.buttons["Switch to the Dark icon"].tap()
    // iOS confirms the icon change with a system alert showing the new icon. XCUITest
    // queries stall while it is up, so tap its OK button by screen position instead.
    sleep(2)
    snap("33-icon-dark")
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.578)).tap()
    sleep(2)
    snap("33b-after-ok")

    let madeBy = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'MIT License'")).firstMatch
    for _ in 0..<6 where !madeBy.isHittable { app.swipeUp() }
    snap("34-settings-bottom")
    XCTAssertTrue(madeBy.exists, "Made by row missing")
    XCTAssertFalse(app.staticTexts["Made in"].exists, "Made in row present")
    waitAndTap(app.buttons["Close"], "Close settings")

    // Support: no tip jar, no social links
    waitAndTap(app.buttons["Support"], "Support")
    sleep(2)
    snap("40-support")
    for gone in ["Threads", "Twitter", "Reddit", "Linkedin"] {
      XCTAssertFalse(app.images[gone].exists, "\(gone) link still present")
    }
    if app.buttons["Close"].exists { app.buttons["Close"].tap() } else { app.swipeDown() }
    sleep(1)

    // Delete the profile: Profiles > Manage > ... > Edit/Move, then swipe to delete
    let manage = app.buttons.matching(identifier: "Manage").firstMatch
    for _ in 0..<4 where !manage.isHittable { app.swipeUp() }
    waitAndTap(manage, "Profiles Manage")
    sleep(1)
    snap("50-profile-list")
    waitAndTap(app.buttons["More"].exists ? app.buttons["More"] : app.navigationBars.buttons.element(boundBy: 1), "list menu")
    waitAndTap(app.buttons["Edit/Move"], "Edit/Move")
    sleep(1)
    sleep(1)
    snap("50b-edit-mode")
    dumpButtons("50b-edit-mode")
    // edit mode shows a red minus per row; tapping it reveals the Delete button
    // the minus control has no accessibility label, so tap it by its position in the row
    let row = app.cells.containing(.staticText, identifier: name).firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 3), "row not found")
    row.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
    sleep(1)
    dumpButtons("50c-after-minus")
    waitAndTap(app.buttons["Delete"], "Delete")
    sleep(1)
    snap("51-list-after-delete")
    XCTAssertFalse(app.staticTexts[name].exists, "profile still listed")
    waitAndTap(app.navigationBars.buttons.firstMatch, "close list")
    XCTAssertTrue(
      app.buttons["Set up a profile step by step"].waitForExistence(timeout: 5), "profile not deleted")
    snap("52-deleted")
  }

  /// Average brightness of a strip near the left edge of the screen (page background).
  private func edgeBrightness() -> CGFloat {
    guard let cg = XCUIScreen.main.screenshot().image.cgImage,
      let crop = cg.cropping(to: CGRect(x: 4, y: cg.height / 2, width: 8, height: 8))
    else { return -1 }
    var px = [UInt8](repeating: 0, count: 4)
    let ctx = CGContext(
      data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(crop, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    return (CGFloat(px[0]) + CGFloat(px[1]) + CGFloat(px[2])) / (3 * 255)
  }
}
