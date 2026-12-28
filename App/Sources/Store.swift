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

    func add(_ s: Saved, picture: CGImage?) {
        if let picture {
            let small = UIImage(cgImage: picture).preparingThumbnail(of: fit(picture, 600))
            try? small?.jpegData(compressionQuality: 0.8)?.write(to: pictureFile(s.id))
        }
        all.insert(s, at: 0); save()
    }
    func update(_ r: Recipe) { if let n = all.firstIndex(where: { $0.id == r.id }) { all[n].recipe = r; save() } }
    func remove(_ id: UUID) { all.removeAll { $0.id == id }; try? FileManager.default.removeItem(at: pictureFile(id)); save() }
    func find(_ id: UUID) -> Saved? { all.first { $0.id == id } }
    func picture(_ id: UUID) -> UIImage? { UIImage(contentsOfFile: pictureFile(id).path) }

    private func pictureFile(_ id: UUID) -> URL { folder.appendingPathComponent(id.uuidString + ".jpg") }
    private func fit(_ i: CGImage, _ side: CGFloat) -> CGSize {
        let k = min(1, side / CGFloat(max(i.width, i.height, 1))); return CGSize(width: CGFloat(i.width) * k, height: CGFloat(i.height) * k)
    }
    private func save() {
        do { try JSONEncoder().encode(all).write(to: file, options: .atomic); problem = nil }
        catch { problem = "That couldn't be saved. Your phone may be full." }
    }
}
