import SwiftUI

struct TimerView: View {
    @ObservedObject var engine: TimerEngine
    @ObservedObject var stats: StatsStore
    @ObservedObject var pipManager: PiPTimerManager
    @Binding var selectedTab: ClockTab

    private var accent: Color {
        engine.currentPhase.primaryColor
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                headerBar

                if engine.isRinging {
                    ringingBanner
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                chronometerCard

                presetStrip

                cycleCustomizationCard

                scheduledAlarmCard

                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
    }

    // MARK: - Top Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            BrandLogoBadge(size: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text("Clock v2")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Chế độ học \(engine.settings.studyMinutes)-\(engine.settings.restMinutes) · Liquid Glass")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            // Quick Streak Pill
            Button {
                withAnimation { selectedTab = .stats }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                    Text("\(stats.currentStreak)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
            }
            .buttonStyle(GlassPressStyle())

            // Quick PiP Button
            Button {
                pipManager.togglePiP()
            } label: {
                Image(systemName: pipManager.isPiPActive ? "pip.exit" : "pip.enter")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(pipManager.isPiPActive ? .black : .white)
                    .frame(width: 38, height: 38)
                    .background(
                        Group {
                            if pipManager.isPiPActive {
                                Circle().fill(accent)
                            } else {
                                Circle().fill(.ultraThinMaterial)
                            }
                        }
                    )
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.32), lineWidth: 1))
            }
            .buttonStyle(GlassPressStyle())
        }
    }

    // MARK: - Active Alarm Ringing Banner

    private var ringingBanner: some View {
        LiquidGlassCard(cornerRadius: 22, padding: 14, accent: .orange) {
            HStack(spacing: 12) {
                Image(systemName: "bell.and.waves.left.and.right.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                    .symbolEffect(.bounce.byLayer, options: .repeating)

                VStack(alignment: .leading, spacing: 2) {
                    Text(engine.settings.autoStopAlarmEnabled
                         ? "Báo thức đang kêu (tự tắt sau \(engine.settings.alarmRingDurationSeconds)s)"
                         : "Báo thức đang kêu!")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Text(engine.statusBannerMessage ?? "Chuyển sang pha mới")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.78))
                }

                Spacer()

                Button {
                    engine.dismissAlarmAndContinue()
                } label: {
                    Text("Tắt chuông")
                        .font(.caption.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Color.orange, in: Capsule())
                }
                .buttonStyle(GlassPressStyle())
            }
        }
    }

    // MARK: - Main Chronometer Glass Ring

    private var chronometerCard: some View {
        LiquidGlassCard(cornerRadius: 32, padding: 22, accent: accent) {
            VStack(spacing: 20) {
                // Phase Indicator & Estimated Finish
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: engine.currentPhase.icon)
                            .font(.caption.bold())
                        Text(engine.currentPhase.title.uppercased())
                            .font(.caption.bold())
                            .tracking(0.8)
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(accent.opacity(0.16), in: Capsule())
                    .overlay(Capsule().strokeBorder(accent.opacity(0.45), lineWidth: 1))

                    Spacer()

                    if let endStr = engine.estimatedEndTimeString {
                        Label("Xong lúc \(endStr)", systemImage: "clock.badge.checkmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.78))
                    } else {
                        Text(engine.cycleDisplayText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }

                // Glowing Liquid Glass Ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 16)

                    Circle()
                        .trim(from: 0, to: max(0.015, engine.progress))
                        .stroke(
                            AngularGradient(
                                colors: [engine.currentPhase.secondaryColor, accent, Color.white.opacity(0.95), accent],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 16, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: accent.opacity(0.55), radius: 14)
                        .animation(.easeInOut(duration: 0.45), value: engine.progress)

                    // Inner Glass Disc
                    Circle()
                        .fill(.ultraThinMaterial)
                        .padding(18)
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                                .padding(18)
                        )

                    VStack(spacing: 6) {
                        Text(TimeFormatters.mmss(engine.remainingSeconds))
                            .font(.system(size: 54, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())

                        Text(engine.cycleDisplayText)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(accent)

                        Text(engine.isRunning
                             ? (engine.settings.enableBackgroundKeepAlive ? "Chạy ngầm · Thoát app vẫn đếm" : "Đang tính giờ tự động")
                             : (engine.isPaused ? "Đã tạm dừng" : "Chạm Bắt Đầu"))
                            .font(.caption2)
                            .foregroundStyle(engine.isRunning && engine.settings.enableBackgroundKeepAlive ? accent.opacity(0.9) : .white.opacity(0.55))
                    }
                }
                .frame(width: 248, height: 248)

                // Control Buttons Row
                HStack(spacing: 14) {
                    // Reset Button
                    Button {
                        engine.resetSession()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                            .frame(width: 52, height: 52)
                            .background(Color.white.opacity(0.09), in: Circle())
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                    }
                    .buttonStyle(GlassPressStyle())

                    // Main Play / Pause Pill
                    LiquidGlassActionButton(
                        title: engine.isRunning ? "Tạm Dừng" : (engine.isPaused ? "Tiếp Tục" : "Bắt Đầu"),
                        icon: engine.isRunning ? "pause.fill" : "play.fill",
                        tint: accent,
                        isProminent: true
                    ) {
                        engine.toggleStartPause()
                    }

                    // Skip Phase Button
                    Button {
                        engine.skipPhase()
                    } label: {
                        Image(systemName: "forward.end.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                            .frame(width: 52, height: 52)
                            .background(Color.white.opacity(0.09), in: Circle())
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                    }
                    .buttonStyle(GlassPressStyle())
                }

                // Live Accumulated Study & Rest Strip (counted from alarm start)
                HStack(spacing: 10) {
                    liveCounterChip(
                        title: "Học hôm nay",
                        value: TimeFormatters.vietnameseDuration(stats.todayRecord.studySeconds),
                        icon: "book.fill",
                        color: TimerPhase.study.primaryColor
                    )
                    liveCounterChip(
                        title: "Nghỉ hôm nay",
                        value: TimeFormatters.vietnameseDuration(stats.todayRecord.restSeconds),
                        icon: "cup.and.saucer.fill",
                        color: TimerPhase.rest.primaryColor
                    )
                }
            }
        }
    }

    private func liveCounterChip(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption.bold())
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.16), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.62))
                Text(value)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.9)
        )
    }

    // MARK: - Quick Presets Strip

    private var presetStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MẪU CHU KỲ NHANH")
                .font(.caption.bold())
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.6))
                .padding(.leading, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(TimerPreset.defaults) { preset in
                        let selected = engine.settings.studyMinutes == preset.studyMinutes &&
                                       engine.settings.restMinutes == preset.restMinutes
                        Button {
                            engine.applyPreset(preset)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(preset.name)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(preset.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(selected ? accent : .white.opacity(0.62))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(selected ? accent.opacity(0.22) : Color.white.opacity(0.07))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(selected ? accent.opacity(0.85) : Color.white.opacity(0.18), lineWidth: 1.1)
                            )
                        }
                        .buttonStyle(GlassPressStyle())
                    }
                }
            }
        }
    }

    // MARK: - Cycle Customization Card

    private var cycleCustomizationCard: some View {
        LiquidGlassCard(cornerRadius: 26, padding: 18, accent: accent) {
            VStack(spacing: 16) {
                HStack {
                    Label("Tùy Chỉnh Chu Kỳ Học - Nghỉ", systemImage: "slider.horizontal.3")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Spacer()
                }

                // Study Minutes Control
                minuteAdjustRow(
                    title: "Thời gian Học",
                    minutes: $engine.settings.studyMinutes,
                    range: 1...180,
                    color: TimerPhase.study.primaryColor
                )

                Divider().overlay(Color.white.opacity(0.12))

                // Rest Minutes Control
                minuteAdjustRow(
                    title: "Thời gian Nghỉ",
                    minutes: $engine.settings.restMinutes,
                    range: 1...60,
                    color: TimerPhase.rest.primaryColor
                )

                Divider().overlay(Color.white.opacity(0.12))

                // Infinite Cycles Toggle + Cycle Count
                Toggle(isOn: $engine.settings.infiniteCycles) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lặp chu kỳ liên tục (∞)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Text("Tự động lặp Học → Nghỉ cho tới khi bạn dừng")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .tint(accent)

                if !engine.settings.infiniteCycles {
                    HStack {
                        Text("Số chu kỳ mục tiêu")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.85))
                        Spacer()
                        Stepper("\(engine.settings.targetCycles) chu kỳ", value: $engine.settings.targetCycles, in: 1...20)
                            .labelsHidden()
                        Text("\(engine.settings.targetCycles) chu kỳ")
                            .font(.subheadline.bold())
                            .foregroundStyle(accent)
                            .frame(width: 72, alignment: .trailing)
                    }
                }

                Toggle(isOn: $engine.settings.autoContinue) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tự động chuyển pha")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Text("Hết học tự chuyển sang nghỉ và ngược lại")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .tint(accent)

                Divider().overlay(Color.white.opacity(0.12))

                Toggle(isOn: $engine.settings.enableBackgroundKeepAlive) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.caption.bold())
                                .foregroundStyle(.green)
                            Text("Chạy ngầm liên tục (Keep-Alive)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white)
                        }
                        Text("Thoát app hay khóa màn hình vẫn chạy & kêu đúng chuông tùy chỉnh (không tắt nhạc đang nghe)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.62))
                    }
                }
                .tint(.green)
            }
        }
    }

    private func minuteAdjustRow(title: String, minutes: Binding<Int>, range: ClosedRange<Int>, color: Color) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                HStack(spacing: 10) {
                    Button {
                        if minutes.wrappedValue > range.lowerBound {
                            minutes.wrappedValue -= 1
                        }
                    } label: {
                        Image(systemName: "minus")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.12), in: Circle())
                    }

                    Text("\(minutes.wrappedValue) phút")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(color)
                        .frame(minWidth: 68)

                    Button {
                        if minutes.wrappedValue < range.upperBound {
                            minutes.wrappedValue += 1
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.12), in: Circle())
                    }
                }
            }

            Slider(
                value: Binding(
                    get: { Double(minutes.wrappedValue) },
                    set: { minutes.wrappedValue = Int($0.rounded()) }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound),
                step: 1
            )
            .tint(color)
        }
    }

    // MARK: - Scheduled Alarm Card

    private var scheduledAlarmCard: some View {
        LiquidGlassCard(cornerRadius: 24, padding: 16, accent: .blue) {
            VStack(spacing: 12) {
                Toggle(isOn: $engine.settings.scheduledStartEnabled) {
                    HStack(spacing: 10) {
                        Image(systemName: "alarm.fill")
                            .foregroundStyle(.cyan)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Hẹn Giờ Báo Bắt Đầu Học")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                            Text(engine.settings.scheduledStartEnabled
                                 ? String(format: "Tự nhắc bắt đầu lúc %02d:%02d", engine.settings.scheduledHour, engine.settings.scheduledMinute)
                                 : "Đặt giờ cố định nhắc bạn vào bàn học")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                    }
                }
                .tint(.cyan)

                if engine.settings.scheduledStartEnabled {
                    HStack {
                        Text("Giờ hẹn:")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                        Spacer()
                        DatePicker(
                            "",
                            selection: Binding(
                                get: {
                                    var comps = DateComponents()
                                    comps.hour = engine.settings.scheduledHour
                                    comps.minute = engine.settings.scheduledMinute
                                    return Calendar.current.date(from: comps) ?? Date()
                                },
                                set: { newDate in
                                    let c = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                                    engine.settings.scheduledHour = c.hour ?? 20
                                    engine.settings.scheduledMinute = c.minute ?? 0
                                }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .colorScheme(.dark)
                    }
                }
            }
        }
    }
}
