import AudioToolbox
import Observation
import UIKit
import UserNotifications

/// Step timers. They carry on when you change step, leave the recipe or lock the phone.
@MainActor @Observable final class Kitchen {
    struct Running: Identifiable, Equatable {
        let id: UUID
        var recipe: UUID
        var label: String
        var step: Int
        var ends: Date
        var pausedAt: Int?
        var rung = false
        func left(_ now: Date = .now) -> Int { pausedAt ?? max(0, Int(ends.timeIntervalSince(now).rounded(.up))) }
    }
    private(set) var running: [Running] = []
    /// Set for the test pictures, so the question about notifications doesn't cover them.
    var quiet = false
    private var ticking: Task<Void, Never>?

    func timer(_ id: UUID) -> Running? { running.first { $0.id == id } }

    func start(_ id: UUID, seconds: Int, label: String, step: Int, recipe: UUID) {
        running.removeAll { $0.id == id }
        let r = Running(id: id, recipe: recipe, label: label, step: step, ends: .now + Double(seconds))
        running.append(r); remind(r); tick()
    }
    func pause(_ id: UUID) { change(id) { $0.pausedAt = $0.left() } }
    func resume(_ id: UUID) { change(id) { $0.ends = .now + Double($0.pausedAt ?? 0); $0.pausedAt = nil } }
    func addMinute(_ id: UUID) {
        change(id) { r in
            if let p = r.pausedAt { r.pausedAt = p + 60 } else { r.ends = max(r.ends, .now) + 60 }
            r.rung = false
        }
    }
    func stop(_ id: UUID) {
        running.removeAll { $0.id == id }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    private func change(_ id: UUID, _ f: (inout Running) -> Void) {
        guard let n = running.firstIndex(where: { $0.id == id }) else { return }
        f(&running[n])
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
        if running[n].pausedAt == nil { remind(running[n]) }
        tick()
    }

    private func tick() {
        guard ticking == nil else { return }
        ticking = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(0.25))
                guard let self else { return }
                for n in self.running.indices where self.running[n].pausedAt == nil && !self.running[n].rung && self.running[n].left() == 0 {
                    self.running[n].rung = true
                    AudioServicesPlayAlertSound(1005)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                if self.running.allSatisfy({ $0.rung || $0.pausedAt != nil }) { self.ticking = nil; return }
            }
        }
    }

    private func remind(_ r: Running) {
        let wait = r.ends.timeIntervalSinceNow
        guard wait > 1, !quiet else { return }
        Task {
            let centre = UNUserNotificationCenter.current()
            guard (try? await centre.requestAuthorization(options: [.alert, .sound])) == true else { return }
            // The timer may have been stopped or changed while the question was on screen.
            guard let now = self.timer(r.id), now.pausedAt == nil, now.ends == r.ends else { return }
            let left = r.ends.timeIntervalSinceNow
            guard left > 0.5 else { return }
            let note = UNMutableNotificationContent()
            note.title = "Timer finished"; note.body = r.label; note.sound = .default
            try? await centre.add(UNNotificationRequest(identifier: r.id.uuidString, content: note, trigger: UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)))
        }
    }
}
