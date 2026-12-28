import Foundation

/// Finds TikTok links, and reads the caption and video address from a TikTok web page.
public enum TikTok {
    public struct Post: Equatable, Sendable {
        public var caption: String
        /// Missing for photo posts.
        public var video: URL?
    }
    public enum Trouble: Error, Equatable { case unavailable, changed }

    /// The first TikTok link in some text. Shared text often has words around it.
    public static func link(in text: String) -> URL? {
        guard let r = text.range(of: #"(https?://)?([a-z0-9-]+\.)*tiktok\.com/[^\s<>"']+"#, options: [.regularExpression, .caseInsensitive]) else { return nil }
        // "eviltiktok.com" and "example.com/tiktok.com/" aren't TikTok.
        if r.lowerBound > text.startIndex, let c = text[..<r.lowerBound].last, c.isLetter || c.isNumber || "/.-_@".contains(c) { return nil }
        var s = String(text[r])
        while let c = s.last, ".,;:!?)]}…".contains(c) { s.removeLast() }
        if let http = s.range(of: #"^http://"#, options: [.regularExpression, .caseInsensitive]) { s.replaceSubrange(http, with: "https://") }
        else if s.range(of: #"^https://"#, options: [.regularExpression, .caseInsensitive]) == nil { s = "https://" + s }
        return URL(string: s).flatMap { isTikTok($0) ? $0 : nil }
    }

    public static func isTikTok(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", let h = url.host?.lowercased() else { return false }
        return h == "tiktok.com" || h.hasSuffix(".tiktok.com")
    }

    /// Whether the text is a link and nothing else, as when someone pastes one into the caption box.
    public static func isOnlyLink(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return !t.contains(where: \.isWhitespace) && link(in: t) != nil
    }

    /// Reads the page's own description of the post. The section's name differs between phone and computer pages, so any will do.
    public static func post(fromPage html: String) throws -> Post {
        guard let mark = html.range(of: "id=\"__UNIVERSAL_DATA_FOR_REHYDRATION__\""),
              let open = html.range(of: ">", range: mark.upperBound..<html.endIndex),
              let close = html.range(of: "</script>", range: open.upperBound..<html.endIndex),
              let all = try? JSONSerialization.jsonObject(with: Data(html[open.upperBound..<close.lowerBound].utf8)) as? [String: Any],
              let scope = all["__DEFAULT_SCOPE__"] as? [String: Any] else { throw Trouble.changed }
        let details = scope.filter { $0.key.contains("video") && $0.key.contains("detail") }.values.compactMap { $0 as? [String: Any] }
        for d in details {
            guard let info = d["itemInfo"] as? [String: Any], let item = info["itemStruct"] as? [String: Any], let caption = item["desc"] as? String else { continue }
            return Post(caption: caption.trimmingCharacters(in: .whitespacesAndNewlines), video: address(item["video"] as? [String: Any] ?? [:]))
        }
        // The section is there but empty: private, deleted, or needs an account.
        throw details.isEmpty ? Trouble.changed : Trouble.unavailable
    }

    private static func address(_ v: [String: Any]) -> URL? {
        let others = (v["bitrateInfo"] as? [[String: Any]] ?? []).flatMap { ($0["PlayAddr"] as? [String: Any])?["UrlList"] as? [String] ?? [] }
        return ([v["playAddr"] as? String ?? ""] + others).lazy.compactMap { URL(string: $0) }.first { $0.scheme == "https" && $0.host != nil }
    }
}
