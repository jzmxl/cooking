import XCTest
@testable import RecipeEngine

final class TikTokTests: XCTestCase {
    private func page(_ key: String, _ detail: String) -> String {
        "<html><script>x</script><script id=\"__UNIVERSAL_DATA_FOR_REHYDRATION__\" type=\"application/json\">{\"__DEFAULT_SCOPE__\":{\"webapp.app-context\":{},\"\(key)\":\(detail)}}</script></html>"
    }
    func testLinks() {
        XCTAssertEqual(TikTok.link(in: "Look at this! https://vm.tiktok.com/ZM12ab/ so good")?.absoluteString, "https://vm.tiktok.com/ZM12ab/")
        XCTAssertEqual(TikTok.link(in: "(www.tiktok.com/@a/video/12).")?.absoluteString, "https://www.tiktok.com/@a/video/12")
        XCTAssertEqual(TikTok.link(in: "http://tiktok.com/t/ZT1")?.absoluteString, "https://tiktok.com/t/ZT1")
        for bad in ["", "chicken", "https://eviltiktok.com/x", "https://example.com/tiktok.com/x", "https://tiktok.com.evil.com/x", "a@tiktok.com/x"] { XCTAssertNil(TikTok.link(in: bad), bad) }
        XCTAssertTrue(TikTok.isOnlyLink(" https://vm.tiktok.com/ZM12ab/\n"))
        XCTAssertFalse(TikTok.isOnlyLink("400g beef https://vm.tiktok.com/ZM12ab/"))
    }
    func testPage() throws {
        let item = #"{"itemInfo":{"itemStruct":{"desc":" 400g beef\n2 eggs \u0026 rice ","video":{"playAddr":"https://v16.tiktok.com/a?b=1\u0026c=2"}}}}"#
        for key in ["webapp.video-detail", "webapp.reflow.video.detail"] {
            let p = try TikTok.post(fromPage: page(key, item))
            XCTAssertEqual(p.caption, "400g beef\n2 eggs & rice")
            XCTAssertEqual(p.video?.absoluteString, "https://v16.tiktok.com/a?b=1&c=2")
        }
    }
    func testOtherAddressAndPhotoPost() throws {
        let other = #"{"itemInfo":{"itemStruct":{"desc":"x","video":{"playAddr":"","bitrateInfo":[{"PlayAddr":{"UrlList":["https://v1.tiktok.com/z"]}}]}}}}"#
        XCTAssertEqual(try TikTok.post(fromPage: page("webapp.video-detail", other)).video?.absoluteString, "https://v1.tiktok.com/z")
        let photos = #"{"itemInfo":{"itemStruct":{"desc":"x","imagePost":{},"video":{"playAddr":""}}}}"#
        XCTAssertNil(try TikTok.post(fromPage: page("webapp.video-detail", photos)).video)
    }
    func testTrouble() {
        XCTAssertThrowsError(try TikTok.post(fromPage: page("webapp.video-detail", #"{"statusCode":10204}"#))) { XCTAssertEqual($0 as? TikTok.Trouble, .unavailable) }
        for bad in ["", "<html>Verify you are human</html>", page("webapp.other", "{}")] {
            XCTAssertThrowsError(try TikTok.post(fromPage: bad)) { XCTAssertEqual($0 as? TikTok.Trouble, .changed) }
        }
    }
}
