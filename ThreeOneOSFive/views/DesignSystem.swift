import AVFoundation
import SwiftUI
import UIKit

enum AppTheme {
    static let accent = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.06, green: 0.58, blue: 1.00, alpha: 1.00)
                : UIColor(red: 0.02, green: 0.43, blue: 0.88, alpha: 1.00)
        }
    )
    static let glow = Color(red: 0.02, green: 0.82, blue: 1.00)
    static let terminal = Color(red: 0.24, green: 1.00, blue: 0.58)
    static let warning = Color(red: 1.00, green: 0.72, blue: 0.16)
    static let orangeDark = Color(red: 0.01, green: 0.05, blue: 0.13)
    static let pageBackground = Color.black.opacity(0.94)
    static let consoleBackground = Color.black.opacity(0.42)
    static let pageInset: CGFloat = 16
    static let rowIconSize: CGFloat = 17
    static let rowIconFrame: CGFloat = 28
    static let fileRowIconSize: CGFloat = 17
    static let fileRowIconFrame: CGFloat = 30
    static let fileRowHeight: CGFloat = 60
    static let appIconSize: CGFloat = 32
    static let emptyIconSize: CGFloat = 30
    static let selectionIconSize: CGFloat = 18
}

// MARK: - Fondo de consola

struct BlazedInterfaceBackground: View {
    @State private var sweep = false
    @State private var flicker = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(red: 0.008, green: 0.016, blue: 0.031)

                RadialGradient(
                    colors: [
                        AppTheme.glow.opacity(0.20),
                        AppTheme.accent.opacity(0.08),
                        Color.black.opacity(0.98)
                    ],
                    center: .top,
                    startRadius: 8,
                    endRadius: max(proxy.size.height, proxy.size.width) * 0.95
                )

                grid(in: proxy.size)

                scanlines(in: proxy.size)

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, AppTheme.glow.opacity(0.30), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 2)
                    .offset(y: sweep ? proxy.size.height : -4)
                    .blur(radius: 1.4)
                    .opacity(reduceMotion ? 0 : 0.9)

                cornerHud(in: proxy.size)
            }
            .ignoresSafeArea()
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 6.5).repeatForever(autoreverses: false)) {
                    sweep = true
                }
                withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                    flicker = true
                }
            }
        }
        .ignoresSafeArea()
    }

    private func grid(in size: CGSize) -> some View {
        Path { path in
            stride(from: CGFloat(0), through: size.width, by: 28).forEach { x in
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            stride(from: CGFloat(0), through: size.height, by: 28).forEach { y in
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
        }
        .stroke(AppTheme.glow.opacity(0.055), lineWidth: 0.5)
    }

    private func scanlines(in size: CGSize) -> some View {
        Path { path in
            stride(from: CGFloat(0), through: size.height, by: 4).forEach { y in
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
        }
        .stroke(Color.black.opacity(0.55), lineWidth: 1)
        .blendMode(.overlay)
        .opacity(flicker ? 0.55 : 0.35)
    }

    private func cornerHud(in size: CGSize) -> some View {
        VStack {
            HStack {
                Text("SYS.BLAZED")
                Spacer()
                Text("SECURE")
            }
            Spacer()
            HStack {
                Text("iOS // CONSOLE")
                Spacer()
                Text(flicker ? "● ONLINE" : "○ ONLINE")
            }
        }
        .font(.system(size: 9, weight: .bold, design: .monospaced))
        .tracking(1.4)
        .foregroundStyle(AppTheme.glow.opacity(0.35))
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .allowsHitTesting(false)
    }
}

// MARK: - Icono de tiro al blanco de precision

struct PrecisionTargetIcon: View {
    var color: Color = AppTheme.glow
    var size: CGFloat = 18

    var body: some View {
        ZStack {
            Circle()
                .stroke(color, lineWidth: max(1.2, size * 0.10))
            Circle()
                .stroke(color.opacity(0.9), lineWidth: max(1.0, size * 0.08))
                .frame(width: size * 0.58, height: size * 0.58)
            Circle()
                .fill(color)
                .frame(width: size * 0.20, height: size * 0.20)
            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(color)
                    .frame(width: max(1.4, size * 0.11), height: size * 0.24)
                    .offset(y: -size * 0.38)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
        }
        .frame(width: size, height: size)
        .shadow(color: color.opacity(0.55), radius: 3)
        .accessibilityHidden(true)
    }
}

// MARK: - Sonidos de activacion

final class ActivationSoundPlayer {
    static let shared = ActivationSoundPlayer()
    private var player: AVAudioPlayer?

    private init() {}

    func playActivation() {
        play(assetName: "ActivationSound")
    }

    func playDeactivation() {
        play(assetName: "DeactivationSound")
    }

    private func play(assetName: String) {
        guard let asset = NSDataAsset(name: assetName) else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            player = try AVAudioPlayer(data: asset.data)
            player?.prepareToPlay()
            player?.play()
        } catch {
            // No interruption to the patch flow if audio cannot play.
        }
    }
}

// MARK: - Paneles

struct HackerCornerBrackets: View {
    var color: Color = AppTheme.glow
    var length: CGFloat = 13
    var lineWidth: CGFloat = 1.3

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            Path { path in
                path.move(to: CGPoint(x: 0, y: length))
                path.addLine(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: length, y: 0))

                path.move(to: CGPoint(x: width - length, y: 0))
                path.addLine(to: CGPoint(x: width, y: 0))
                path.addLine(to: CGPoint(x: width, y: length))

                path.move(to: CGPoint(x: width, y: height - length))
                path.addLine(to: CGPoint(x: width, y: height))
                path.addLine(to: CGPoint(x: width - length, y: height))

                path.move(to: CGPoint(x: length, y: height))
                path.addLine(to: CGPoint(x: 0, y: height))
                path.addLine(to: CGPoint(x: 0, y: height - length))
            }
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))
        }
        .allowsHitTesting(false)
    }
}

extension View {
    func hackerPanel(
        cornerRadius: CGFloat = 16,
        tint: Color = AppTheme.glow,
        active: Bool = true,
        brackets: Bool = true
    ) -> some View {
        self
            .background(
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.86),
                        tint.opacity(active ? 0.10 : 0.04),
                        Color.black.opacity(0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(tint.opacity(active ? 0.52 : 0.24), lineWidth: 1)
            )
            .overlay {
                if brackets {
                    HackerCornerBrackets(color: tint.opacity(active ? 0.95 : 0.38))
                        .padding(3)
                }
            }
            .shadow(color: tint.opacity(active ? 0.20 : 0.05), radius: 16)
    }
}

struct HackerSectionHeader: View {
    let title: String
    var systemImage: String? = nil
    var tint: Color = AppTheme.glow

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
            }
            Text(title)
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .tracking(2.0)
            Rectangle()
                .fill(tint.opacity(0.35))
                .frame(height: 1)
        }
        .foregroundStyle(tint)
        .accessibilityAddTraits(.isHeader)
    }
}

struct HackerStatusRow: View {
    let label: String
    let value: String
    var tint: Color = AppTheme.glow
    var valueTint: Color = .white

    var body: some View {
        HStack(spacing: 8) {
            Text(">")
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundStyle(tint.opacity(0.7))
            Text(label.uppercased())
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(.white.opacity(0.62))
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(valueTint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

// MARK: - Aviso de activación

struct HackerActivationBanner: View {
    let title: String
    let optionName: String
    let detail: String
    var tint: Color = AppTheme.terminal
    var isRestore: Bool = false
    var isLoading: Bool = false
    @State private var spin = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(tint.opacity(0.22), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: 0.32)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(spin ? 360 : 0))
                    .animation(
                        reduceMotion ? nil : .linear(duration: 1.05).repeatForever(autoreverses: false),
                        value: spin
                    )
                Image(systemName: isLoading ? "scope" : (isRestore ? "arrow.uturn.backward" : "checkmark.shield.fill"))
                    .font(.system(size: 19, weight: .black))
                    .foregroundStyle(tint)
            }
            .frame(width: 48, height: 48)
            .shadow(color: tint.opacity(0.65), radius: 10)

            Text(title.uppercased())
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .tracking(1.8)
                .foregroundStyle(tint)
                .multilineTextAlignment(.center)

            Rectangle()
                .fill(tint.opacity(0.35))
                .frame(height: 1)

            if !optionName.isEmpty {
                HStack(spacing: 6) {
                    Text(">")
                        .foregroundStyle(tint.opacity(0.75))
                    Text(optionName.uppercased())
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.62)
                }
                .font(.system(size: 16, weight: .heavy, design: .monospaced))
            }

            if !detail.isEmpty {
                Text(detail.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(tint.opacity(0.85))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .frame(maxWidth: 310)
        .hackerPanel(cornerRadius: 18, tint: tint)
        .onAppear {
            guard !reduceMotion else { return }
            spin = true
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Botones y marca

struct BlazeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .center)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.black.opacity(configuration.isPressed ? 0.62 : 0.42))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.glow.opacity(configuration.isPressed ? 0.95 : 0.55), lineWidth: 1)
            )
            .overlay(alignment: .topLeading) {
                HackerCornerBrackets(color: AppTheme.glow.opacity(0.8), length: 8, lineWidth: 1)
                    .padding(2)
            }
            .modifier(BlazePulseGlow())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.18), value: configuration.isPressed)
    }
}

struct BlazePulseButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .modifier(BlazePulseGlow())
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct BlazePulseGlow: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    func body(content: Content) -> some View {
        content
            .shadow(color: AppTheme.glow.opacity(pulse ? 0.42 : 0.16), radius: pulse ? 13 : 5)
            .animation(reduceMotion ? nil : .easeInOut(duration: 1.15).repeatForever(autoreverses: true), value: pulse)
            .onAppear {
                guard !reduceMotion else { return }
                pulse = true
            }
    }
}

struct AnimatedBrandTitle: View {
    var title = "EXTERNAL BLAZED X"
    var subtitle: String? = nil
    var alignment: HorizontalAlignment = .leading
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var illuminated = false

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(title)
                .font(.system(size: subtitle == nil ? 16 : 23, weight: .black, design: .monospaced))
                .tracking(subtitle == nil ? 1.4 : 3.0)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .tracking(2.2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .foregroundStyle(
            LinearGradient(
                colors: illuminated
                    ? [.white, AppTheme.glow, .white]
                    : [AppTheme.glow, .white],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .shadow(color: AppTheme.glow.opacity(illuminated ? 0.85 : 0.3),
                radius: illuminated ? 13 : 4)
        .onAppear {
            guard !reduceMotion else { illuminated = true; return }
            withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) {
                illuminated = true
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct BlazedBrandArtwork: View {
    var size: CGFloat = 68

    var body: some View {
        Image("BlazedXPortrait")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(
                Circle()
                    .stroke(AppTheme.glow.opacity(0.72), lineWidth: 1)
            )
            .shadow(color: AppTheme.glow.opacity(0.35), radius: 10)
            .accessibilityLabel("EXTERNAL BLAZED X")
    }
}

struct AppRowIcon: View {
    let systemName: String
    var tint: Color = AppTheme.accent
    var symbolSize: CGFloat = AppTheme.rowIconSize
    var frameSize: CGFloat = AppTheme.rowIconFrame

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(tint.opacity(0.12))
            Image(systemName: systemName)
                .font(.system(size: symbolSize, weight: .medium))
                .foregroundStyle(tint)
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
    }
}

struct AppSearchField: View {
    @Binding var text: String
    let prompt: String
    let clearLabel: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField(prompt, text: $text)
                .font(.system(.body, design: .monospaced))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearLabel)
            }
        }
        .padding(.horizontal, 11)
        .frame(minHeight: 36)
        .background(
            Color(uiColor: .secondarySystemFill),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .padding(.horizontal, AppTheme.pageInset)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

struct AppLogo: View {
    var size: CGFloat = 44

    var body: some View {
        Image("BlazedXLogo")
            .resizable()
            .scaledToFill()
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        .accessibilityHidden(true)
    }
}
