import SwiftUI

/// Single-line text: static if it fits in the available width, otherwise continuously scrolling in a loop.
struct MarqueeText: View {
    let text: String
    let font: Font
    var speed: CGFloat = 28
    var gap: CGFloat = 32
    var fade: CGFloat = 8

    @State private var textWidth: CGFloat = 0
    @State private var containerWidth: CGFloat = 0
    @State private var startDate = Date()

    private var overflows: Bool { containerWidth > 0 && textWidth > containerWidth + 0.5 }

    var body: some View {
        // Invisible text: reserves the height of one line and measures the available width.
        Text(text).font(font).lineLimit(1).opacity(0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { containerWidth = $0 }
            .background(alignment: .leading) {
                // Natural width of the text, without affecting the layout.
                Text(text).font(font).fixedSize().opacity(0)
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { textWidth = $0 }
            }
            .overlay(alignment: .leading) { content }
            .clipped()
            .mask { edgeMask }
            .onChange(of: text) { startDate = Date() }
    }

    @ViewBuilder
    private var content: some View {
        if overflows {
            TimelineView(.animation) { context in
                let cycle = Double(textWidth + gap)
                let travelled = context.date.timeIntervalSince(startDate) * Double(speed)
                let x = -CGFloat(travelled.truncatingRemainder(dividingBy: cycle))
                HStack(spacing: gap) {
                    Text(text).font(font).lineLimit(1).fixedSize()
                    Text(text).font(font).lineLimit(1).fixedSize()
                }
                .offset(x: x)
            }
        } else {
            Text(text).font(font).lineLimit(1)
        }
    }

    /// Slight fade on the edges while the text scrolls.
    @ViewBuilder
    private var edgeMask: some View {
        if overflows {
            let f = min(fade / containerWidth, 0.2)
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: f),
                    .init(color: .black, location: 1 - f),
                    .init(color: .clear, location: 1),
                ],
                startPoint: .leading, endPoint: .trailing
            )
        } else {
            Color.black
        }
    }
}
