import Foundation
import RecipeEngine

/// Opens a TikTok link the way a phone's browser would, and saves the video. Only TikTok is contacted.
enum TikTokFetch {
    struct Result { var caption: String; var video: URL?; var trouble: String? }
    struct Failure: LocalizedError { var errorDescription: String? }

    static let instead = "In TikTok, tap Share, then Save video, and choose it from Photos here."

    static func get(_ link: URL) async throws -> Result {
        // The video's address only works along with the cookies the page sets, so both go through one session.
        let c = URLSessionConfiguration.ephemeral
        c.httpAdditionalHeaders = ["User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", "Accept-Language": "en"]
        c.timeoutIntervalForRequest = 30
        let session = URLSession(configuration: c)
        defer { session.finishTasksAndInvalidate() }

        let post: TikTok.Post
        do {
            let (data, _) = try await session.data(from: link)
            post = try TikTok.post(fromPage: String(decoding: data, as: UTF8.self))
        } catch TikTok.Trouble.unavailable {
            throw Failure(errorDescription: "TikTok won't show that video without an account. It may be private or deleted. \(instead)")
        } catch TikTok.Trouble.changed {
            throw Failure(errorDescription: "TikTok didn't hand over that video. \(instead)")
        } catch { throw plain(error) }

        guard let address = post.video else { return Result(caption: post.caption, trouble: "That post has no video, so only the caption was fetched.") }
        do { return Result(caption: post.caption, video: try await save(address, session)) }
        catch let e where stopped(e) { throw CancellationError() }
        catch { return Result(caption: post.caption, trouble: "The caption was fetched, but not the video. \(instead)") }
    }

    private static func save(_ address: URL, _ session: URLSession) async throws -> URL {
        var r = URLRequest(url: address)
        r.setValue("https://www.tiktok.com/", forHTTPHeaderField: "Referer")
        let (file, response) = try await session.download(for: r)
        defer { try? FileManager.default.removeItem(at: file) }
        guard (response as? HTTPURLResponse)?.statusCode == 200, response.mimeType?.hasPrefix("video/") == true else { throw URLError(.badServerResponse) }
        let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
        try FileManager.default.moveItem(at: file, to: to)
        return to
    }

    private static func stopped(_ e: Error) -> Bool { e is CancellationError || (e as? URLError)?.code == .cancelled }
    private static func plain(_ e: Error) -> Error {
        if stopped(e) { return CancellationError() }
        switch (e as? URLError)?.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost, .dataNotAllowed:
            return Failure(errorDescription: "TikTok couldn't be reached. Check you're online and try again.")
        default: return Failure(errorDescription: "TikTok didn't hand over that video. \(instead)")
        }
    }
}
