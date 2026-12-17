import SwiftUI
import MediaPlayer

// MARK: - Navigation Tabs

enum ClockTab: Int, CaseIterable, Identifiable {
    case timer = 0
    case audio = 1
    case pip = 2
    case stats = 3
    case menu = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .timer: return "25-5"
        case .audio: return "Âm & Loa"
        case .pip: return "PiP"
        case .stats: return "Chuỗi"
        case .menu: return "Menu"
        }
    }

    var icon: String {
        switch self {
        case .timer: return "timer"
        case .audio: return "speaker.wave.3.fill"
        case .pip: return "pip.enter"
        case .stats: return "flame.fill"
        case .menu: return "square.grid.2x2.fill"
        }
    }
}

// MARK: - Ambient Liquid Glass Background

struct LiquidGlassBackground: View {
    let phase: TimerPhase
    @State private var animateOrbs = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.05, blue: 0.09),
                    Color(red: 0.05, green: 0.08, blue: 0.14),
                    Color(red: 0.02, green: 0.04, blue: 0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Floating liquid cyan / mint orbs
            Circle()
                .fill(phase.primaryColor.opacity(0.24))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: animateOrbs ? -95 : -135, y: animateOrbs ? -250 : -295)

            Circle()
                .fill(phase.secondaryColor.opacity(0.22))
                .frame(width: 300, height: 300)
                .blur(radius: 95)
                .offset(x: animateOrbs ? 130 : 100, y: animateOrbs ? 120 : 185)

            Circle()
                .fill(Color(red: 0.45, green: 0.28, blue: 0.96).opacity(0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 85)
                .offset(x: animateOrbs ? -100 : -45, y: animateOrbs ? 300 : 250)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 7.5).repeatForever(autoreverses: true), value: animateOrbs)
        .animation(.easeInOut(duration: 0.9), value: phase)
        .onAppear {
            animateOrbs = true
        }
    }
}

// MARK: - Liquid Glass Card

struct LiquidGlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 26
    var padding: CGFloat = 18
    var accent: Color = Color(red: 0.13, green: 0.83, blue: 0.93)
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)

                    // Liquid top-left specular sheen
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.14),
                                    Color.white.opacity(0.03),
                                    accent.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.38),
                                accent.opacity(0.22),
                                Color.white.opacity(0.08),
                                accent.opacity(0.30)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.15
                    )
            )
            .shadow(color: Color.black.opacity(0.35), radius: 18, x: 0, y: 10)
    }
}

// MARK: - Liquid Glass Pill Button

struct LiquidGlassActionButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = Color(red: 0.13, green: 0.83, blue: 0.93)
    var isProminent: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(
                ZStack {
                    if isProminent {
                        LinearGradient(
                            colors: [tint.opacity(0.88), tint.opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .clipShape(Capsule())
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.55), tint.opacity(0.35)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.1
                    )
            )
            .shadow(color: isProminent ? tint.opacity(0.36) : Color.black.opacity(0.25), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(GlassPressStyle())
    }
}

struct GlassPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// MARK: - Floating Liquid Glass Bottom Menu Bar

struct LiquidGlassTabBar: View {
    @Binding var selectedTab: ClockTab
    let accentColor: Color
    @Namespace private var tabNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ClockTab.allCases) { tab in
                let isSelected = (selectedTab == tab)
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) {
                        selectedTab = tab
                    }
                    let gen = UIImpactFeedbackGenerator(style: .light)
                    gen.impactOccurred()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 17, weight: isSelected ? .bold : .medium))
                            .symbolEffect(.bounce, value: isSelected)
                        Text(tab.title)
                            .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.58))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [accentColor.opacity(0.52), accentColor.opacity(0.24)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    Capsule()
                                        .strokeBorder(Color.white.opacity(0.45), lineWidth: 0.9)
                                )
                                .matchedGeometryEffect(id: "active_glass_pill", in: tabNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.14), Color.white.opacity(0.03)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.45), accentColor.opacity(0.28), Color.white.opacity(0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
        )
        .shadow(color: Color.black.opacity(0.45), radius: 22, x: 0, y: 10)
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }
}

// MARK: - Native System Volume Slider (MPVolumeView)

struct SystemVolumeSliderView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let volumeView = MPVolumeView(frame: .zero)
        volumeView.tintColor = UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1.0)
        return volumeView
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

// MARK: - Brand Logo Badge

struct BrandLogoBadge: View {
    var size: CGFloat = 40

    var body: some View {
        Image("BrandLogo")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.cyan.opacity(0.85), Color.white.opacity(0.35)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
            )
            .shadow(color: Color.cyan.opacity(0.35), radius: 8, x: 0, y: 4)
    }
}
