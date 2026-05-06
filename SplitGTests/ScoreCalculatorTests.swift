import XCTest
@testable import SplitG

final class ScoreCalculatorTests: XCTestCase {
    func testPerfectMiddle() {
        let s = ScoreCalculator.score(splitRatio: 0.5, confidence: 0.9)
        XCTAssertEqual(s.value, 10)
        XCTAssertEqual(s.label, "Legendary Split")
    }

    func testTopOfG() {
        let s = ScoreCalculator.score(splitRatio: 0.0, confidence: 0.9)
        XCTAssertEqual(s.value, 1)
    }

    func testBottomOfG() {
        let s = ScoreCalculator.score(splitRatio: 1.0, confidence: 0.9)
        XCTAssertEqual(s.value, 1)
    }

    func testSlightlyHigh() {
        let s = ScoreCalculator.score(splitRatio: 0.6, confidence: 0.9)
        XCTAssertEqual(s.value, 8)
    }

    func testWayOff() {
        let s = ScoreCalculator.score(splitRatio: 0.2, confidence: 0.9)
        XCTAssertEqual(s.value, 4)
    }

    func testLowConfidenceSplash() {
        let s = ScoreCalculator.score(splitRatio: 0.5, confidence: 0.1)
        XCTAssertEqual(s.value, 1)
        XCTAssertEqual(s.label, "Splash")
    }

    func testScoreIsClampedAtOne() {
        let s = ScoreCalculator.score(splitRatio: 1.5, confidence: 0.9)
        XCTAssertGreaterThanOrEqual(s.value, 1)
    }
}
