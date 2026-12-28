import RecipeEngine
import SwiftUI

/// One thing to do per screen, big enough to read from across the worktop.
struct CookView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Kitchen.self) private var kitchen
    var recipe: Recipe
    /// Page 0 is getting everything out; steps follow.
    @State var page = 0
    var video: URL?
    @State private var out = Set<UUID>()
    @State private var clip: Clip?

    private var offset: Int { recipe.ingredients.isEmpty ? 0 : 1 }
    private var pages: Int { recipe.steps.count + offset }

    var body: some View {
        VStack(spacing: 0) {
            header.padding(.horizontal, 20).padding(.top, 8)
            TabView(selection: $page) {
                if offset == 1 { ready.tag(0) }
                ForEach(Array(recipe.steps.enumerated()), id: \.element.id) { n, s in step(n, s).tag(n + offset) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            elsewhere
            footer.padding(.horizontal, 20).padding(.vertical, 10)
        }
        .background(Look.night.ignoresSafeArea())
        .sheet(item: $clip) { ClipView(clip: $0) }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Text(recipe.title).lineLimit(1).foregroundStyle(Look.soft)
                Spacer()
                Text(page < offset ? "Get ready" : "\(page - offset + 1) of \(recipe.steps.count)").monospacedDigit().foregroundStyle(Look.soft)
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).foregroundStyle(Look.text).frame(width: 44, height: 44).contentShape(.rect) }.accessibilityLabel("Close")
            }
            HStack(spacing: 4) { ForEach(0..<recipe.steps.count, id: \.self) { n in (n <= page - offset ? Look.amber : Look.line).frame(height: 4).clipShape(.capsule) } }
                .accessibilityHidden(true)
        }
    }

    private var ready: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text("Get everything out").font(.largeTitle.weight(.semibold)).foregroundStyle(Look.text).padding(.bottom, 14)
                ForEach(grouped(recipe.ingredients), id: \.0) { group, items in
                    if !group.isEmpty { Text(group).font(.headline).foregroundStyle(Look.soft).padding(.top, 12) }
                    ForEach(items) { i in
                        Button { if !out.insert(i.id).inserted { out.remove(i.id) } } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                Image(systemName: out.contains(i.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(out.contains(i.id) ? Look.amber : Look.soft)
                                Text(capital(i.line)).foregroundStyle(out.contains(i.id) ? Look.soft : Look.text).multilineTextAlignment(.leading)
                            }
                            .font(.title3).frame(maxWidth: .infinity, minHeight: 46, alignment: .leading).contentShape(.rect)
                        }
                        .buttonStyle(.plain).accessibilityAddTraits(out.contains(i.id) ? .isSelected : [])
                    }
                }
            }
            .padding(24)
        }
    }

    private func step(_ n: Int, _ s: Step) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(s.text).font(s.text.count > 130 ? .title.weight(.semibold) : .largeTitle.weight(.semibold)).foregroundStyle(Look.text)
                    .fixedSize(horizontal: false, vertical: true)
                if !s.needs.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("You need").font(.headline).foregroundStyle(Look.soft)
                        ForEach(s.needs, id: \.self) { Text(capital($0)).font(.title3).foregroundStyle(Look.text) }
                    }
                }
                if let video, let range = RecipeEngine.clip(n, in: recipe), let at = s.start {
                    ShowMe(at: at) { clip = Clip(url: video, title: "Step \(n + 1)", text: s.text, range: range) }
                }
                ForEach(s.timers) { t in TimerBar(timer: t, label: s.text, step: n, recipe: recipe.id) }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(24)
        }
    }

    /// Timers going on other steps, so the oven isn't forgotten.
    @ViewBuilder private var elsewhere: some View {
        let others = kitchen.running.filter { $0.recipe == recipe.id && $0.step != page - offset }
        if !others.isEmpty {
            TimelineView(.periodic(from: .now, by: 0.5)) { t in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(others) { r in
                            Button { withAnimation { page = r.step + offset } } label: {
                                HStack(spacing: 8) { Text("Step \(r.step + 1)"); Text(r.rung ? "Done" : clock(r.left(t.date))).monospacedDigit().fontWeight(.semibold) }
                                    .foregroundStyle(r.rung ? Look.onAmber : Look.amber).padding(.horizontal, 16).frame(minHeight: 44)
                                    .background(r.rung ? Look.amber : Look.raised, in: .capsule)
                            }
                            .accessibilityHint("Goes to that step")
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.bottom, 4)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if page > 0 { Button { withAnimation { page -= 1 } } label: { Label("Back", systemImage: "arrow.left") }.buttonStyle(QuietButton()).frame(maxWidth: 130) }
            Button { if page + 1 < pages { withAnimation { page += 1 } } else { dismiss() } } label: {
                Text(page < offset ? "Start" : page + 1 < pages ? "Next" : "Finish")
            }
            .buttonStyle(NextButton(quiet: page >= offset && !(recipe.steps[page - offset].timers.isEmpty)))
        }
    }
}

/// Only one amber button at a time: when the step has a timer, that is the amber one.
struct NextButton: ButtonStyle {
    var quiet: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(quiet ? Look.text : Look.onAmber).frame(maxWidth: .infinity, minHeight: 54)
            .background((quiet ? Look.raised : Look.amber).opacity(configuration.isPressed ? 0.75 : 1), in: .rect(cornerRadius: 14))
    }
}

struct TimerBar: View {
    @Environment(Kitchen.self) private var kitchen
    var timer: StepTimer, label: String, step: Int, recipe: UUID

    var body: some View {
        if let r = kitchen.timer(timer.id) {
            TimelineView(.periodic(from: .now, by: 0.25)) { t in going(r, t.date) }
        } else {
            Button { kitchen.start(timer.id, seconds: timer.seconds, label: label, step: step, recipe: recipe) } label: {
                HStack { Text(clock(timer.seconds)).font(.title.weight(.semibold).monospacedDigit()); Spacer(); Label("Start timer", systemImage: "play.fill").font(.headline) }
                    .foregroundStyle(Look.onAmber).padding(.horizontal, 18).frame(maxWidth: .infinity, minHeight: 68).background(Look.amber, in: .rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    private func going(_ r: Kitchen.Running, _ now: Date) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(r.rung ? "Time's up" : clock(r.left(now))).font(.system(size: 52, weight: .semibold).monospacedDigit()).foregroundStyle(Look.amber)
                .contentTransition(.numericText()).accessibilityLabel(r.rung ? "Time's up" : "\(r.left(now)) seconds left")
            HStack(spacing: 10) {
                if r.rung { small("Done") { kitchen.stop(r.id) } }
                else {
                    small(r.pausedAt == nil ? "Pause" : "Carry on") { r.pausedAt == nil ? kitchen.pause(r.id) : kitchen.resume(r.id) }
                    small("Cancel") { kitchen.stop(r.id) }
                }
                small("+1 min") { kitchen.addMinute(r.id) }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Look.raised, in: .rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).stroke(Look.amber, lineWidth: r.rung ? 2 : 0) }
    }
    private func small(_ t: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) { Text(t).font(.headline).foregroundStyle(Look.text).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 46).background(Look.line, in: .rect(cornerRadius: 12)) }.buttonStyle(.plain)
    }
}
