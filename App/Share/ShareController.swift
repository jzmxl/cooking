import UIKit
import UniformTypeIdentifiers

/// "Cookalong" in the share sheet. Finds the TikTok link and passes it to the app.
final class ShareController: UIViewController {
    private let words = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        words.numberOfLines = 0; words.textAlignment = .center; words.font = .preferredFont(forTextStyle: .title3); words.adjustsFontForContentSizeCategory = true
        let done = UIButton(configuration: .borderedProminent(), primaryAction: UIAction(title: "Done") { [weak self] _ in self?.finish() })
        let stack = UIStackView(arrangedSubviews: [words, done])
        stack.axis = .vertical; stack.spacing = 24; stack.alignment = .center; stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
                                     stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28)])
        words.text = "Opening Cookalong"
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task {
            guard let link = await link() else { words.text = "There's no TikTok link in that. Share a TikTok video instead."; return }
            var c = URLComponents(); c.scheme = "cookalong"; c.host = "add"; c.queryItems = [URLQueryItem(name: "link", value: link.absoluteString)]
            if let url = c.url, await open(url) { finish() } else {
                // iOS can refuse to let a share button open its app.
                UIPasteboard.general.string = link.absoluteString
                words.text = "The link is copied. Open Cookalong, tap Add a video, then paste it."
            }
        }
    }

    private func link() async -> URL? {
        let items = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
        for p in items.flatMap({ $0.attachments ?? [] }) {
            for type in [UTType.url, .plainText] where p.hasItemConformingToTypeIdentifier(type.identifier) {
                let v = try? await p.loadItem(forTypeIdentifier: type.identifier)
                let text = (v as? URL)?.absoluteString ?? v as? String ?? (v as? Data).map { String(decoding: $0, as: UTF8.self) } ?? ""
                if let l = TikTok.link(in: text) { return l }
            }
        }
        return items.compactMap { $0.attributedContentText?.string }.lazy.compactMap { TikTok.link(in: $0) }.first
    }

    /// Apple gives share buttons no official way to open their app, so this finds the running application and asks it by name.
    private func open(_ url: URL) async -> Bool {
        typealias Open = @convention(c) (AnyObject, Selector, NSURL, NSDictionary, (@convention(block) (Bool) -> Void)?) -> Void
        let name = NSSelectorFromString("openURL:options:completionHandler:")
        var next: UIResponder? = self
        while let r = next {
            if r is UIApplication, r.responds(to: name), let method = r.method(for: name) {
                return await withCheckedContinuation { c in
                    var answered = false
                    let answer: (Bool) -> Void = { ok in if !answered { answered = true; c.resume(returning: ok) } }
                    unsafeBitCast(method, to: Open.self)(r, name, url as NSURL, [:], { ok in DispatchQueue.main.async { answer(ok) } })
                    // No answer counts as a no, so the link still gets copied.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { answer(false) }
                }
            }
            next = r.next
        }
        return false
    }
    private func finish() { extensionContext?.completeRequest(returningItems: nil) }
}
