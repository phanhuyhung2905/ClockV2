import SwiftUI
import UIKit

struct MenuSettingsView: View {
    @ObservedObject var engine: TimerEngine
    @ObservedObject var stats: StatsStore
    @ObservedObject var pipManager: PiPTimerManager
    @ObservedObject var notificationManager: NotificationManager
    @Binding var selectedTab: ClockTab

    @State private var showResetAlert = false
    @State private var previewMilestone: StreakMilestone? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                brandHeroMenuCard

                quickMenuGrid

                notificationPermissionCard

                backgroundKeepAliveCard

                dataManagementCard

                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
        .alert("Xóa toàn bộ thống kê?", isPresented: $showResetAlert) {
            Button("Hủy", role: .cancel) {}
            Button("Xóa tất cả", role: .destructive) {
                stats.resetAllStats()
            }
        } message: {
            Text("Tổng thời gian học, nghỉ và chuỗi streak sẽ được đặt lại về 0.")
        }
        .sheet(item: $previewMilestone) { milestone in
            MilestonePosterSheet(
                milestone: milestone,
                totalStudySeconds: stats.totalStudySeconds,
                totalRestSeconds: stats.totalRestSeconds,
                isUnlocked: stats.isMilestoneUnlocked(milestone)
            )
        }
    }

    // MARK: - Brand Hero Menu Card

    private var brandHeroMenuCard: some View {
        LiquidGlassCard(cornerRadius: 30, padding: 20, accent: .cyan) {
            HStack(spacing: 16) {
                BrandLogoBadge(size: 74)

                VStack(alignment: .leading, spacing: 5) {
                    Text("Clock v2")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Liquid Glass Focus Edition")
                        .font(.caption.bold())
                        .foregroundStyle(.cyan)
                    Text("Chu kỳ hiện tại: \(engine.settings.studyMinutes)p học · \(engine.settings.restMinutes)p nghỉ")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.68))
                }
                Spacer()
            }
        }
    }

    // MARK: - Modern Liquid Glass Quick Menu Grid

    private var quickMenuGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MENU TRUY CẬP NHANH")
                .font(.caption.bold())
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.62))
                .padding(.leading, 4)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                menuTile(
                    title: "Báo Thức 25-5",
                    subtitle: "Đếm chu kỳ học nghỉ",
                    icon: "timer",
                    color: .cyan
                ) {
                    withAnimation { selectedTab = .timer }
                }

                menuTile(
                    title: "Âm Báo & Loa",
                    subtitle: "Tải file & chỉnh volume",
                    icon: "speaker.wave.3.fill",
                    color: Color(red: 0.24, green: 0.52, blue: 0.98)
                ) {
                    withAnimation { selectedTab = .audio }
                }

                menuTile(
                    title: "Cửa Sổ PiP",
                    subtitle: pipManager.isPiPActive ? "Đang nổi trên màn hình" : "Thu nhỏ nhanh",
                    icon: "pip.enter",
                    color: .mint
                ) {
                    withAnimation { selectedTab = .pip }
                }

                menuTile(
                    title: "Thẻ Streak 3-300",
                    subtitle: "Xem & tải ảnh kỷ niệm",
                    icon: "photo.artframe",
                    color: .orange
                ) {
                    previewMilestone = .days3
                }
            }
        }
    }

    private func menuTile(title: String, subtitle: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            LiquidGlassCard(cornerRadius: 22, padding: 15, accent: color) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(color)
                        .frame(width: 40, height: 40)
                        .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(GlassPressStyle())
    }

    // MARK: - Notification Status Card

    private var notificationPermissionCard: some View {
        let isAllowed = (notificationManager.authorizationStatus == .authorized ||
                         notificationManager.authorizationStatus == .provisional)

        return LiquidGlassCard(cornerRadius: 24, padding: 16, accent: isAllowed ? .green : .orange) {
            HStack(spacing: 12) {
                Image(systemName: isAllowed ? "bell.badge.fill" : "bell.slash.fill")
                    .font(.title2)
                    .foregroundStyle(isAllowed ? .green : .orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Thông báo chạy nền & khóa màn hình")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Text(isAllowed
                         ? "Đã bật — Clock v2 sẽ báo đúng giờ kể cả khi tắt màn hình"
                         : "Chưa cấp quyền — Bấm để bật thông báo báo thức")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.68))
                }

                Spacer()

                if !isAllowed {
                    Button("Bật") {
                        if notificationManager.authorizationStatus == .denied,
                           let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        } else {
                            notificationManager.requestPermission()
                        }
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.orange, in: Capsule())
                }
            }
        }
    }

    // MARK: - Background Keep-Alive Card

    private var backgroundKeepAliveCard: some View {
        LiquidGlassCard(cornerRadius: 24, padding: 16, accent: engine.settings.enableBackgroundKeepAlive ? .green : .white) {
            Toggle(isOn: $engine.settings.enableBackgroundKeepAlive) {
                HStack(spacing: 12) {
                    Image(systemName: "bolt.horizontal.circle.fill")
                        .font(.title2)
                        .foregroundStyle(engine.settings.enableBackgroundKeepAlive ? .green : .white.opacity(0.5))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Chế độ chạy ngầm liên tục")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text(engine.settings.enableBackgroundKeepAlive
                             ? "Đã bật — Thoát ra vẫn chạy 25-5, phát chuông tự tải & dự phòng 30 chu kỳ thông báo"
                             : "Đang tắt — Chỉ dùng thông báo hệ thống khi thoát app")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.68))
                    }
                }
            }
            .tint(.green)
        }
    }

    // MARK: - Data Management Card

    private var dataManagementCard: some View {
        LiquidGlassCard(cornerRadius: 24, padding: 16, accent: .white) {
            VStack(spacing: 12) {
                HStack {
                    Text("Quản Lý Dữ Liệu")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Text("v2.0")
                        .font(.caption.bold())
                        .foregroundStyle(.cyan)
                }

                Button {
                    engine.resetSession()
                } label: {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Đặt lại phiên đồng hồ hiện tại")
                        Spacer()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.88))
                    .padding(.vertical, 8)
                }

                Divider().overlay(Color.white.opacity(0.12))

                Button(role: .destructive) {
                    showResetAlert = true
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text("Xóa toàn bộ thống kê & chuỗi streak")
                        Spacer()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.red.opacity(0.9))
                    .padding(.vertical, 8)
                }
            }
        }
    }
}
