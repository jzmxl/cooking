import XCTest
@testable import RecipeEngine

/// Prints every sample as the app would show it, for reading by eye: `swift test --filter DumpTests`.
func show(_ r: Recipe) -> String {
    var s = "== \(r.title) | \(r.serves ?? "-") | \(r.minutes.map(String.init) ?? "-") min\n"
    for i in r.ingredients { s += "  * [\(i.amount)] \(i.name)\(i.group.map { "  <\($0)>" } ?? "")\(i.check.map { "   !! \($0)" } ?? "")\n" }
    for (n, x) in r.steps.enumerated() { s += "  \(n + 1). \(x.text)   needs=\(x.needs) t=\(x.timers.map(\.seconds))\n" }
    return s + r.notes.map { "  note: \($0)\n" }.joined()
}
final class DumpTests: XCTestCase {
    func testDump() { print("  #real\n" + show(RecipeEngine.read(VideoNotes(speech: Samples.realReader)))); for (n, v) in Samples.unseen { print("  #\(n)\n" + show(RecipeEngine.read(v))) } }
}
