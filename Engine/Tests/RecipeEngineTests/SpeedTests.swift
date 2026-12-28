import XCTest
@testable import RecipeEngine

final class SpeedTests: XCTestCase {
    /// Long chat with no full stops must not make the phone hang.
    func testLongRunOnSpeechIsQuick() {
        let bare = { (s: String) in s.replacingOccurrences(of: "[.,!?]", with: "", options: .regularExpression) }
        let chat = bare(Samples.chat[0].text + " " + Samples.unseen.first { $0.0 == "vlog" }!.1.speech[0].text)
        for (name, s) in [("chat", chat), ("chat x4", Array(repeating: chat, count: 4).joined(separator: " and ")), ("once", Array(repeating: "once when you get in the car with the people on the way to the shop if you want", count: 12).joined(separator: " ")),
                          ("messy", bare(Samples.messy[0].text)), ("all", Samples.heard.map { bare($0.1) }.joined(separator: " "))] {
            let t = Date(); _ = RecipeEngine.read(VideoNotes(speech: say(s))); let d = Date().timeIntervalSince(t)
            print("  SPEED \(name) \(s.split(separator: " ").count) words \(String(format: "%.2f", d)) s")
            XCTAssertLessThan(d, 3, name)
        }
    }
}
