import SwiftUI

struct PiPLauncherView: View {
    @ObservedObject var engine: TimerEngine
    @ObservedObject var pipManager: PiPTimerManager

    @State private var launchMode: PiPLaunchMode = .floatingTimerAndApp
    @State private var showAddAppSheet = false
    @State private var newAppName = ""
    @State private var newAppURL = ""
    @State private var webBrowserTarget: QuickAppItem? = nil

    enum PiPLaunchMode: String, CaseIterable {
        case floatingTimerAndApp = "Thu nhỏ Clock + Mở App"
        case embeddedWebPiP = "Mở Web/Video PiP"
    }

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                header

                livePiPControlCard

                modePickerSection

                appSelectionGrid

                iOSPiPGuideCard

                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
        .sheet(isPresented: $showAddAppSheet) {
            addCustomAppSheet
        }
        .sheet(item: $webBrowserTarget) { target in
            PiPWebBrowserSheet(appName: target.name, initialURLString: target.fallbackWebURL)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Mở PiP Nhanh")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Thu nhỏ thành cửa sổ phụ nổi trên màn hình iPhone")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }
            Spacer()
            Image(systemName: "pip.fill")
                .font(.system(size: 28))
                .foregroundStyle(.cyan)
        }
    }

    // MARK: - Live PiP Control & Preview Card

    private var livePiPControlCard: some View {
        LiquidGlassCard(cornerRadius: 28, padding: 18, accent: engine.currentPhase.primaryColor) {
            VStack(spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(pipManager.isPiPActive ? Color.green : Color.cyan)
                            .frame(width: 8, height: 8)
                        Text(pipManager.isPiPActive ? "Cửa sổ PiP đang nổi trên màn hình" : "Cửa sổ PiP sẵn sàng")
                            .font(.caption.bold())
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    Spacer()
                    Text(TimeFormatters.mmss(engine.remainingSeconds))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(engine.currentPhase.primaryColor)
                }

                // Mini visual preview of the floating PiP card
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.15), lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: max(0.05, engine.progress))
                            .stroke(engine.currentPhase.primaryColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int((engine.progress * 100).rounded()))%")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(engine.currentPhase.title.uppercased())
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(engine.currentPhase.primaryColor)
                        Text(TimeFormatters.mmss(engine.remainingSeconds))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("Clock v2 · Cửa sổ phụ nổi toàn hệ thống")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                }
                .padding(14)
                .background(Color.black.opacity(0.36), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(engine.currentPhase.primaryColor.opacity(0.45), lineWidth: 1)
                )

                LiquidGlassActionButton(
                    title: pipManager.isPiPActive ? "Thu Hồi Cửa Sổ PiP" : "Bật Cửa Sổ PiP Nổi Ngay",
                    icon: pipManager.isPiPActive ? "pip.exit" : "pip.enter",
                    tint: pipManager.isPiPActive ? .orange : engine.currentPhase.primaryColor,
                    isProminent: true
                ) {
                    pipManager.togglePiP()
                }

                if let note = pipManager.statusNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    // MARK: - Mode Picker

    private var modePickerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Chế độ PiP", selection: $launchMode) {
                ForEach(PiPLaunchMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .colorScheme(.dark)

            Text(launchMode == .floatingTimerAndApp
                 ? "Chọn ứng dụng bên dưới: Clock v2 sẽ thu nhỏ thành cửa sổ phụ PiP nổi trên màn hình và tự mở ứng dụng bạn chọn."
                 : "Chọn nền tảng bên dưới để mở trình duyệt hỗ trợ thu nhỏ video thành cửa sổ phụ PiP ngay lập tức.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.68))
                .padding(.horizontal, 4)
        }
    }

    // MARK: - App Selection Grid

    private var appSelectionGrid: some View {
        VStack(spacing: 12) {
            HStack {
                Text("CHỌN ỨNG DỤNG HIỂN THỊ")
                    .font(.caption.bold())
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.62))
                Spacer()
                Button {
                    showAddAppSheet = true
                } label: {
                    Label("Thêm App", systemImage: "plus.circle.fill")
                        .font(.caption.bold())
                        .foregroundStyle(.cyan)
                }
            }

            LazyVGrid(columns: gridColumns, spacing: 12) {
                ForEach(pipManager.allApps) { app in
                    let chipColor = Color(hex: app.accentHex)
                    Button {
                        handleSelectApp(app)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: app.iconSystemName)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(chipColor)
                                .frame(width: 38, height: 38)
                                .background(chipColor.opacity(0.18), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(launchMode == .floatingTimerAndApp ? "PiP + Mở app" : "Mở PiP Web")
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.58))
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.32), chipColor.opacity(0.30)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                    }
                    .buttonStyle(GlassPressStyle())
                    .contextMenu {
                        if app.isCustom {
                            Button(role: .destructive) {
                                pipManager.removeCustomApp(app)
                            } label: {
                                Label("Xóa ứng dụng này", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - iOS PiP Info Card

    private var iOSPiPGuideCard: some View {
        LiquidGlassCard(cornerRadius: 22, padding: 14, accent: .white) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.cyan)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mẹo dùng PiP mượt trên iOS")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                    Text("Do cơ chế bảo mật iOS không cho phép ép app bên thứ 3 vào cửa sổ nhỏ trực tiếp, Clock v2 dùng PiP gốc của Apple để thu nhỏ đồng hồ nổi trên mọi app bạn mở, hoặc mở video web trong chế độ PiP tích hợp.")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.68))
                }
            }
        }
    }

    // MARK: - Add Custom App Sheet

    private var addCustomAppSheet: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.04, green: 0.06, blue: 0.11).ignoresSafeArea()
                VStack(spacing: 16) {
                    TextField("Tên ứng dụng (VD: Duolingo, Quizlet)", text: $newAppName)
                        .padding(14)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)

                    TextField("Link web hoặc URL Scheme (VD: https://quizlet.com)", text: $newAppURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .padding(14)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)

                    LiquidGlassActionButton(title: "Lưu Ứng Dụng", icon: "checkmark", tint: .cyan) {
                        pipManager.addCustomApp(name: newAppName, urlOrScheme: newAppURL)
                        newAppName = ""
                        newAppURL = ""
                        showAddAppSheet = false
                    }
                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Thêm App / Link PiP")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { showAddAppSheet = false }
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
    }

    private func handleSelectApp(_ app: QuickAppItem) {
        switch launchMode {
        case .floatingTimerAndApp:
            pipManager.launchAppWithFloatingPiP(app)
        case .embeddedWebPiP:
            webBrowserTarget = app
        }
    }
}
