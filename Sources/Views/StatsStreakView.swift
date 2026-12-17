import SwiftUI

struct StatsStreakView: View {
    @ObservedObject var stats: StatsStore
    @State private var selectedMilestoneForSheet: StreakMilestone? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                header

                streakHeroCard

                totalsGridCard

                weeklyChartCard

                milestoneGalleryCard

                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
        .sheet(item: $selectedMilestoneForSheet) { milestone in
            MilestonePosterSheet(
                milestone: milestone,
                totalStudySeconds: stats.totalStudySeconds,
                totalRestSeconds: stats.totalRestSeconds,
                isUnlocked: stats.isMilestoneUnlocked(milestone)
            )
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Thống Kê & Chuỗi")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Tổng thời gian học - nghỉ & thành tựu streak mỗi ngày")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }
            Spacer()
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 28))
                .foregroundStyle(.cyan)
        }
    }

    // MARK: - Streak Hero Card

    private var streakHeroCard: some View {
        LiquidGlassCard(cornerRadius: 28, padding: 18, accent: .orange) {
            VStack(spacing: 14) {
                HStack(alignment: .center) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.orange, .red.opacity(0.85)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 56, height: 56)
                                .shadow(color: .orange.opacity(0.45), radius: 12)

                            Image(systemName: "flame.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(stats.currentStreak) ngày liên tiếp")
                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Kỷ lục cao nhất: \(stats.bestStreak) ngày · \(stats.totalCompletedCycles) chu kỳ")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                    Spacer()
                }

                // Progress bar toward next milestone (3 / 10 / 30 / 300)
                if let next = stats.nextMilestone {
                    let ratio = min(1.0, Double(stats.currentStreak) / Double(next.rawValue))
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Mốc ảnh kỷ niệm tiếp theo: \(next.rawValue) ngày")
                                .font(.caption.bold())
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            Text("\(stats.currentStreak)/\(next.rawValue)")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.12))
                                Capsule()
                                    .fill(LinearGradient(colors: [.orange, .cyan], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: max(8, geo.size.width * ratio))
                            }
                        }
                        .frame(height: 8)
                    }
                } else {
                    Text("Bạn đã chinh phục toàn bộ mốc huyền thoại 300 ngày!")
                        .font(.caption.bold())
                        .foregroundStyle(.cyan)
                }
            }
        }
    }

    // MARK: - Total Study & Rest Grid

    private var totalsGridCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                statMetricCard(
                    title: "TỔNG HỌC (TẤT CẢ)",
                    value: TimeFormatters.vietnameseDuration(stats.totalStudySeconds),
                    subtitle: "Hôm nay: \(TimeFormatters.vietnameseDuration(stats.todayRecord.studySeconds))",
                    icon: "bolt.fill",
                    color: TimerPhase.study.primaryColor
                )

                statMetricCard(
                    title: "TỔNG NGHỈ (TẤT CẢ)",
                    value: TimeFormatters.vietnameseDuration(stats.totalRestSeconds),
                    subtitle: "Hôm nay: \(TimeFormatters.vietnameseDuration(stats.todayRecord.restSeconds))",
                    icon: "leaf.fill",
                    color: TimerPhase.rest.primaryColor
                )
            }

            LiquidGlassCard(cornerRadius: 20, padding: 14, accent: .cyan) {
                HStack {
                    Label("Tỷ lệ Tập trung / Tổng thời gian", systemImage: "scope")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.85))
                    Spacer()
                    Text("\(stats.focusPercentage)%")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.cyan)
                }
            }
        }
    }

    private func statMetricCard(title: String, value: String, subtitle: String, icon: String, color: Color) -> some View {
        LiquidGlassCard(cornerRadius: 24, padding: 16, accent: color) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.subheadline.bold())
                        .foregroundStyle(color)
                        .frame(width: 30, height: 30)
                        .background(color.opacity(0.18), in: Circle())
                    Spacer()
                }
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(.white.opacity(0.62))
                Text(value)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(color.opacity(0.9))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 7-Day Bar Chart

    private var weeklyChartCard: some View {
        let days = stats.last7Days
        let maxSec = max(60, days.map { $0.record.totalSeconds }.max() ?? 60)

        return LiquidGlassCard(cornerRadius: 26, padding: 18, accent: .cyan) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Biểu Đồ 7 Ngày Gần Nhất", systemImage: "calendar.badge.clock")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    HStack(spacing: 10) {
                        legendDot(color: TimerPhase.study.primaryColor, text: "Học")
                        legendDot(color: TimerPhase.rest.primaryColor, text: "Nghỉ")
                    }
                }

                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, entry in
                        let studyRatio = CGFloat(entry.record.studySeconds) / CGFloat(maxSec)
                        let restRatio = CGFloat(entry.record.restSeconds) / CGFloat(maxSec)

                        VStack(spacing: 6) {
                            ZStack(alignment: .bottom) {
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: 18, height: 110)

                                VStack(spacing: 2) {
                                    if entry.record.restSeconds > 0 {
                                        Capsule()
                                            .fill(TimerPhase.rest.primaryColor)
                                            .frame(width: 18, height: max(6, 108 * restRatio))
                                    }
                                    if entry.record.studySeconds > 0 {
                                        Capsule()
                                            .fill(TimerPhase.study.primaryColor)
                                            .frame(width: 18, height: max(6, 108 * studyRatio))
                                    }
                                }
                            }
                            .frame(height: 110, alignment: .bottom)

                            Text(entry.label)
                                .font(.caption2.weight(entry.isToday ? .bold : .medium))
                                .foregroundStyle(entry.isToday ? .cyan : .white.opacity(0.62))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.caption2).foregroundStyle(.white.opacity(0.72))
        }
    }

    // MARK: - Milestone Poster Gallery (3 - 10 - 30 - 300 days)

    private var milestoneGalleryCard: some View {
        LiquidGlassCard(cornerRadius: 26, padding: 18, accent: .purple) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Ảnh Kỷ Niệm Chuỗi (3 · 10 · 30 · 300)", systemImage: "photo.artframe")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Text("Tự động hiện khi chạm mốc, hoặc chạm vào từng thẻ để xem & tải ảnh về máy")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.65))
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(StreakMilestone.allCases) { milestone in
                        let unlocked = stats.isMilestoneUnlocked(milestone)
                        Button {
                            selectedMilestoneForSheet = milestone
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: milestone.iconName)
                                        .font(.title3)
                                        .foregroundStyle(milestone.accentColor)
                                    Spacer()
                                    Image(systemName: unlocked ? "checkmark.seal.fill" : "eye.circle")
                                        .font(.caption)
                                        .foregroundStyle(unlocked ? .green : .white.opacity(0.5))
                                }

                                Text("\(milestone.rawValue) Ngày")
                                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.white)

                                Text(unlocked ? "Đã mở khóa · Tải ảnh" : "Xem mẫu & tải thử")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(unlocked ? milestone.accentColor : .white.opacity(0.6))
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                milestone.gradientColors[0].opacity(unlocked ? 0.28 : 0.12),
                                                Color.white.opacity(0.04)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(
                                        unlocked ? milestone.accentColor.opacity(0.8) : Color.white.opacity(0.18),
                                        lineWidth: 1.1
                                    )
                            )
                        }
                        .buttonStyle(GlassPressStyle())
                    }
                }
            }
        }
    }
}
