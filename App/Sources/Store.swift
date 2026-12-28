import Foundation
import Observation
import RecipeEngine
import UIKit

struct Saved: Codable, Identifiable, Equatable, Hashable {
    var recipe: Recipe
    var added = Date()
    var heard = ""
    var seen: [String] = []
    var caption = ""
    /// The video's file name, while it's kept for "Show me".
    var video: String?
    var factor: Double?
    var metric: Bool?
    /// The recipe for the servings chosen on its page.
    var shown: Recipe { RecipeEngine.adjusted(recipe, by: factor ?? 1, metric: metric ?? false) }
    var id: UUID { recipe.id }
}

/// Recipes live in one file on the phone, with a small picture each.
@MainActor @Observable final class Store {
    private(set) var all: [Saved] = []
    private(set) var problem: String?
    private let folder: URL
    private var file: URL { folder.appendingPathComponent("recipes.json") }

    init(folder: URL? = nil) {
        self.folder = folder ?? URL.applicationSupportDirectory.appending(path: "Recipes")
        try? FileManager.default.createDirectory(at: self.folder, withIntermediateDirectories: true)
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do { all = try JSONDecoder().decode([Saved].self, from: Data(contentsOf: file)) }
        catch {
            // Never overwrite a file that couldn't be read.
            try? FileManager.default.moveItem(at: file, to: self.folder.appendingPathComponent("recipes-unreadable-\(Int(Date().timeIntervalSince1970)).json"))
            problem = "Your saved recipes couldn't be opened. A copy has been kept."
        }
    }

    /// Moves the video in beside the recipe, if there's one worth keeping.
    func add(_ new: Saved, picture: CGImage?, video: URL? = nil) {
        var s = new
        if let video, s.recipe.steps.contains(where: { $0.start != nil }) {
            let name = s.id.uuidString + "." + (video.pathExtension.isEmpty ? "mp4" : video.pathExtension)
            var to = folder.appendingPathComponent(name)
            if (try? FileManager.default.moveItem(at: video, to: to)) != nil {
                s.video = name
                var v = URLResourceValues(); v.isExcludedFromBackup = true; try? to.setResourceValues(v)
            }
        }
        if let picture {
            let small = UIImage(cgImage: picture).preparingThumbnail(of: fit(picture, 600))
            try? small?.jpegData(compressionQuality: 0.8)?.write(to: pictureFile(s.id))
        }
        all.insert(s, at: 0); save()
    }
    func update(_ r: Recipe) { if let n = all.firstIndex(where: { $0.id == r.id }) { all[n].recipe = r; save() } }
    func set(_ id: UUID, factor: Double? = nil, metric: Bool? = nil) {
        guard let n = all.firstIndex(where: { $0.id == id }) else { return }
        if let factor { all[n].factor = factor }
        if let metric { all[n].metric = metric }
        save()
    }

    func video(_ id: UUID) -> URL? {
        guard let name = find(id)?.video else { return nil }
        let u = folder.appendingPathComponent(name); return FileManager.default.fileExists(atPath: u.path) ? u : nil
    }
    func videoSize(_ id: UUID) -> String? {
        guard let u = video(id), let n = try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return nil }
        return Int64(n).formatted(.byteCount(style: .file))
    }
    func removeVideo(_ id: UUID) {
        if let u = video(id) { try? FileManager.default.removeItem(at: u) }
        if let n = all.firstIndex(where: { $0.id == id }) { all[n].video = nil; save() }
    }
    func remove(_ id: UUID) { if let u = video(id) { try? FileManager.default.removeItem(at: u) }; all.removeAll { $0.id == id }; try? FileManager.default.removeItem(at: pictureFile(id)); save() }
    func find(_ id: UUID) -> Saved? { all.first { $0.id == id } }
    func picture(_ id: UUID) -> UIImage? { UIImage(contentsOfFile: pictureFile(id).path) }

    // MARK: Backup

    func backup() throws -> Data {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        var pictures: [String: Data] = [:]
        for s in all { pictures[s.id.uuidString] = try? Data(contentsOf: pictureFile(s.id)) }
        let recipes = all.map { s in var s = s; s.video = nil; return s }
        return try e.encode(Backup(app: "Cookalong", version: 1, made: Date(), recipes: recipes, pictures: pictures))
    }
    /// Adds what's missing. A recipe already on the phone is never replaced.
    func restore(_ data: Data) throws -> (added: Int, already: Int) {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        let b = try d.decode(Backup.self, from: data)
        guard b.app == "Cookalong" else { throw CocoaError(.fileReadCorruptFile) }
        let had = Set(all.map(\.id)); var seen = had
        let new = b.recipes.filter { seen.insert($0.id).inserted }
        for s in new { if let p = b.pictures[s.id.uuidString], UIImage(data: p) != nil { try? p.write(to: pictureFile(s.id)) } }
        all = (all + new.map { var s = $0; s.video = nil; return s }).sorted { $0.added > $1.added }
        if !new.isEmpty { save() }
        return (new.count, b.recipes.count - new.count)
    }
    struct Backup: Codable {
        var app: String
        var version: Int
        var made: Date
        var recipes: [Saved]
        /// Small pictures, by recipe id.
        var pictures: [String: Data]
    }

    private func pictureFile(_ id: UUID) -> URL { folder.appendingPathComponent(id.uuidString + ".jpg") }
    private func fit(_ i: CGImage, _ side: CGFloat) -> CGSize {
        let k = min(1, side / CGFloat(max(i.width, i.height, 1))); return CGSize(width: CGFloat(i.width) * k, height: CGFloat(i.height) * k)
    }
    private func save() {
        do { try JSONEncoder().encode(all).write(to: file, options: .atomic); problem = nil }
        catch { problem = "That couldn't be saved. Your phone may be full." }
    }
}
