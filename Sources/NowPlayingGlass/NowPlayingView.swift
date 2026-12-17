import SwiftUI

/// Widget content: tinted background (the blur is applied to the window, see `WindowBlur`),
/// artwork at the top left, title, "artist – album" and buttons.
struct NowPlayingView: View {
    @ObservedObject var model: NowPlayingModel
    /// Observed settings: the view updates live when they change.
    @ObservedObject var settings: AppSettings

    private var config: GlassConfig { settings.config }

    @State private var hoveringArtwork = false
    /// Command whose button is briefly "lit" (click or shortcut).
    @State private var flashing: PlayerCommand?

    private var subtitle: String {
        guard let info = model.info else { return "" }
        if info.album.isEmpty { return info.artist }
        if info.artist.isEmpty { return info.album }
        return "\(info.artist) – \(info.album)"
    }

    var body: some View {
        let side = config.size
        let padding = side * config.paddingRatio
        let shape = RoundedRectangle(cornerRadius: side * config.cornerRadiusRatio, style: .continuous)

        VStack(alignment: .leading, spacing: 0) {
            artworkView(side: side * config.artworkRatio)

            Spacer(minLength: 0)

            Text(model.info?.title ?? "")
                .font(.system(size: side * config.titleFontRatio, weight: config.titleWeight))
                .lineLimit(1)
                .truncationMode(.tail)

            MarqueeText(
                text: subtitle,
                font: .system(size: side * config.artistFontRatio, weight: config.artistWeight),
                speed: config.marqueeSpeed,
                gap: config.marqueeGap
            )
            .foregroundStyle(.primary.opacity(config.secondaryOpacity))
            .padding(.top, side * 0.01)

            controls(side: side)
                .padding(.top, side * 0.06)
        }
        .padding(padding)
        .frame(width: side, height: side, alignment: .topLeading)
        .background { tintLayer }
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(config.borderOpacity), lineWidth: config.borderWidth))
        .preferredColorScheme(config.preferredColorScheme)
        .focusEffectDisabled()
        .onChange(of: model.commandPulse) { _, pulse in
            guard let pulse else { return }
            withAnimation { flashing = pulse.command }
            DispatchQueue.main.asyncAfter(deadline: .now() + config.buttonBounceDuration) {
                // Do not cut short the effect of a more recent command.
                guard model.commandPulse == pulse else { return }
                withAnimation { flashing = nil }
            }
        }
    }

    // MARK: Background

    /// Tint with adjustable opacity and a highlight at the top left, laid over the window's blur.
    private var tintLayer: some View {
        ZStack {
            config.tint.opacity(config.tintOpacity)
            LinearGradient(
                colors: [.white.opacity(config.highlightOpacity), .clear],
                startPoint: .topLeading, endPoint: .center
            )
        }
    }

    // MARK: Artwork

    @ViewBuilder
    private func artworkView(side: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: side * config.artworkCornerRatio, style: .continuous)
        Group {
            if let image = model.artwork {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Rectangle().fill(.primary.opacity(0.12))
                    Image(systemName: "music.note")
                        .font(.system(size: side * 0.4, weight: .semibold))
                        .foregroundStyle(.primary.opacity(0.5))
                }
            }
        }
        .frame(width: side, height: side)
        .overlay {
            // Hover: light veil + translucent "expand" symbol.
            ZStack {
                Color.black.opacity(config.artworkHoverDim)
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: side * 0.3, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .opacity(hoveringArtwork ? 1 : 0)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
        .contentShape(shape)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) { hoveringArtwork = hovering }
        }
        .onTapGesture { model.openPlayer() }
        .modifier(LinkPointerStyle())
    }

    // MARK: Buttons

    private func controls(side: CGFloat) -> some View {
        let icon = side * config.buttonRatio
        let isPlaying = model.info?.state == .playing
        return HStack {
            controlButton(.previous, symbol: "backward.fill", size: icon, opacity: config.secondaryOpacity)
            Spacer(minLength: 0)
            controlButton(.playPause, symbol: isPlaying ? "pause.fill" : "play.fill", size: icon * 1.15,
                          opacity: 0.9)
            Spacer(minLength: 0)
            controlButton(.next, symbol: "forward.fill", size: icon, opacity: config.secondaryOpacity)
        }
        .padding(.horizontal, side * 0.02)
    }

    private func controlButton(
        _ command: PlayerCommand, symbol: String, size: CGFloat, opacity: Double
    ) -> some View {
        Button { model.send(command) } label: {
            Image(systemName: symbol)
                .font(.system(size: size, weight: config.buttonWeight))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size * 1.8, height: size * 1.6)
                .contentShape(Rectangle())
        }
        .buttonStyle(TransportButtonStyle(
            bounced: flashing == command,
            baseOpacity: opacity,
            scale: config.buttonBounceScale
        ))
        .focusEffectDisabled()
    }
}

/// "Link" mouse pointer over the artwork (the API requires macOS 15; on macOS 14 the pointer is left unchanged).
private struct LinkPointerStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15, *) {
            content.pointerStyle(.link)
        } else {
            content
        }
    }
}

/// Bounce: the icon grows then springs back to its size, with no color change.
/// Triggered while pressed and after every command (click or shortcut).
private struct TransportButtonStyle: ButtonStyle {
    let bounced: Bool
    let baseOpacity: Double
    let scale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let active = bounced || configuration.isPressed
        configuration.label
            .foregroundStyle(Color.primary.opacity(baseOpacity))
            .scaleEffect(active ? scale : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.4), value: active)
    }
}
