import SwiftUI

enum Theme {
    static let background = Color(red: 0.945, green: 0.945, blue: 0.949)
    static let surface = Color.white
    static let ink = Color(red: 0.110, green: 0.110, blue: 0.118)
    static let muted = Color(red: 0.557, green: 0.557, blue: 0.576)
    static let line = Color(red: 0.898, green: 0.898, blue: 0.918)
    static let green = Color(red: 0.204, green: 0.780, blue: 0.349)
    static let greenSoft = Color(red: 0.855, green: 0.957, blue: 0.878)
    static let lime = Color(red: 0.620, green: 0.855, blue: 0.275)
    static let cyan = Color(red: 0.196, green: 0.776, blue: 0.776)
    static let purple = Color(red: 0.620, green: 0.455, blue: 0.945)
    static let gold = Color(red: 0.945, green: 0.620, blue: 0.180)
    static let today = Color(red: 0.173, green: 0.173, blue: 0.180)
}

struct CardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 10, y: 2)
    }
}

extension View {
    func cardSurface() -> some View {
        modifier(CardSurface())
    }
}

struct PageHeader: View {
    let leading: String

    var body: some View {
        ZStack {
            Text("周练")
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.ink)
            HStack {
                Text(leading)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.muted)
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }
}

struct RingMetric: View {
    let progress: Double
    let value: String
    let caption: String
    let color: Color

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.18), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: min(1, max(0, progress)))
                    .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .opacity(progress > 0 ? 1 : 0)
                Text(value)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .frame(width: 78, height: 78)

            Text(caption)
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .cardSurface()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(caption) \(value)")
    }
}
