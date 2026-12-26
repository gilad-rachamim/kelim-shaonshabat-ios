import XCTest

final class ShaonShabatUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = true }

    private func launch(guide: Bool = false, realPermission: Bool = false) {
        app.launchEnvironment = realPermission ? ["UITEST_RESET": "1"] : ["UITEST_RESET": "1", "UITEST_FAKEAUTH": "1"]
        app.launchArguments = ["-seenGuide", guide ? "NO" : "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func has(_ part: String, _ wait: TimeInterval = 15) -> Bool {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch.waitForExistence(timeout: wait)
    }

    private func tap(_ id: String) {
        let button = app.buttons[id].firstMatch
        _ = button.waitForExistence(timeout: 15)
        // גוררים מהשוליים: גרירה באמצע המסך מסובבת את גלגל השעה במקום לגלול
        // שורה שמאחורי כפתור ההוספה נחשבת "לחיצה" אבל הלחיצה נופלת על הכפתור
        let add = app.buttons["add"].firstMatch
        func covered() -> Bool { id.hasPrefix("row-") && add.exists && add.frame.intersects(button.frame) }
        for _ in 0..<8 where !(button.exists && button.isHittable && !covered()) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.8))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.25)))
        }
        XCTAssertTrue(button.exists, "missing button \(id)")
        button.tap()
    }

    func testFirstRunGuide() {
        launch(guide: true)
        XCTAssertTrue(has("ושותק לבד"))
        audit("0-guide-1")
        tap("next")
        shot("0-guide-2")
        tap("next")
        XCTAssertTrue(has("במצב שקט"))
        audit("0-guide-3")
        tap("next")
        XCTAssertTrue(app.buttons["add"].waitForExistence(timeout: 10))
    }

    func testAddToggleEditDelete() {
        launch()
        XCTAssertTrue(has("אין צלצול מתוכנן"))
        audit("1-empty")
        tap("add")
        audit("2-edit")
        tap("save")
        XCTAssertTrue(app.buttons["row-07:30"].waitForExistence(timeout: 10))
        XCTAssertTrue(has("הצלצול הבא"))
        audit("3-home")
        let toggle = app.switches.firstMatch
        toggle.tap()
        XCTAssertTrue(has("אין צלצול מתוכנן"), "switching off should clear the next ring")
        toggle.tap()
        XCTAssertTrue(has("הצלצול הבא"))
        tap("row-07:30")
        tap("delete")
        XCTAssertTrue(has("עוד אין צלצולים"))
    }

    func testListenShowsHalfMinuteRing() {
        launch()
        tap("add")
        tap("listen")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "נפסק לבד בעוד")).firstMatch.waitForExistence(timeout: 5))
        shot("4-listen")
        tap("listen")
    }

    /// צילום לדף החנות: כמה צלצולים בציר השבת
    func testStoreShot() {
        app.launchEnvironment = ["UITEST_RESET": "1", "UITEST_FAKEAUTH": "1", "UITEST_SEED": "1"]
        app.launchArguments = ["-seenGuide", "YES"]
        app.launch()
        XCTAssertTrue(app.buttons["row-23:15"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["row-16:30"].waitForExistence(timeout: 5))
        shot("7-store-home")
    }

    /// בלי זיוף: ההרשאה האמיתית של iOS, רישום אמיתי במערכת ההתראות והתראת ניסיון
    func testRealNotificationSchedule() {
        launch(realPermission: true)
        tap("add")
        tap("save")
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 15), "no permission dialog")
        allow.tap()
        XCTAssertTrue(app.buttons["row-07:30"].waitForExistence(timeout: 10))
        tap("check")
        XCTAssertTrue(has("צלצולים רשומים בטלפון: 1"), "iOS should hold one pending notification")
        audit("5-check")
        tap("testRing")
        XCUIDevice.shared.press(.home)
        let banner = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "צלצול ניסיון")).firstMatch
        let arrived = banner.waitForExistence(timeout: 30)
        shot("6-banner")
        XCTAssertTrue(arrived, "test notification did not arrive")
    }
}
