import SwiftUI

/// Look B: near-black, with amber for whatever you do next.
enum Look {
    static let night = Color(red: 0.078, green: 0.094, blue: 0.122)
    static let raised = Color(red: 0.122, green: 0.145, blue: 0.184)
    static let line = Color(red: 0.227, green: 0.259, blue: 0.314)
    static let text = Color(red: 0.949, green: 0.957, blue: 0.969)
    static let soft = Color(red: 0.682, green: 0.718, blue: 0.769)
    static let amber = Color(red: 1, green: 0.725, blue: 0.22)
    static let onAmber = Color(red: 0.169, green: 0.114, blue: 0)
}

struct AmberButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(Look.onAmber)
            .frame(maxWidth: .infinity, minHeight: 54).padding(.horizontal, 16)
            .background(Look.amber.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 14))
    }
}

struct QuietButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(Look.text)
            .frame(maxWidth: .infinity, minHeight: 54).padding(.horizontal, 16)
            .background(Look.raised.opacity(configuration.isPressed ? 0.6 : 1), in: .rect(cornerRadius: 14))
    }
}

func capital(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

func clock(_ seconds: Int) -> String {
    let s = max(0, seconds)
    return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
}
