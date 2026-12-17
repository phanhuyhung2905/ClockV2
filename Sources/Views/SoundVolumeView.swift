import SwiftUI
import UniformTypeIdentifiers

struct SoundVolumeView: View {
    @ObservedObject var engine: TimerEngine
    @ObservedObject var audioManager: AudioManager

    @State private var selectedTarget: SoundTarget = .studyEnd
    @State private var showFileImporter = false
    @State private var importFeedback: String? = nil

    enum SoundTarget: String, CaseIterable {
        case studyEnd = "Hết giờ Học"
        case restEnd = "Hết giờ Nghỉ"
    }

    private var activeSoundID: String {
        selectedTarget == .studyEnd ? engine.settings.studyEndSoundID : engine.settings.restEndSoundID
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                header

                volumeMixerCard

                uploadCustomSoundCard

                soundLibraryCard

                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.audio, .mp3, .wav, .mpeg4Audio, .aiff],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                if let imported = audioManager.importCustomSound(from: url) {
                    assignSound(imported.id)
                    importFeedback = "Đã tải lên thành công: \(imported.name)"
                }
            case .failure(let error):
                importFeedback = "Không thể mở tệp: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Âm Báo & Âm Lượng")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Tải nhạc chuông cá nhân & điều chỉnh loa báo thức")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }
            Spacer()
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(.cyan)
        }
    }

    // MARK: - Alarm Volume Mixer Card

    private var volumeMixerCard: some View {
        LiquidGlassCard(cornerRadius: 28, padding: 18, accent: .cyan) {
            VStack(spacing: 16) {
                HStack {
                    Label("Chỉnh Âm Lượng Báo Thức", systemImage: "speaker.wave.3.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Text("\(Int((engine.settings.alarmVolume * 100).rounded()))%")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.cyan)
                }

                // Live Audio Spectrum Visualizer
                HStack(spacing: 5) {
                    ForEach(0..<18, id: \.self) { index in
                        let baseHeight: CGFloat = 8
                        let factor = sin(Double(index) * 0.55 + Double(audioManager.currentMeterLevel) * 6.0) * 0.5 + 0.5
                        let dynamicHeight = audioManager.playingSoundID != nil
                            ? max(baseHeight, CGFloat(audioManager.currentMeterLevel) * CGFloat(engine.settings.alarmVolume) * 44 * CGFloat(0.45 + 0.55 * factor))
                            : baseHeight + CGFloat(engine.settings.alarmVolume) * 10 * CGFloat(index % 3 == 0 ? 1.0 : 0.45)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.cyan, Color(red: 0.24, green: 0.52, blue: 0.98)],
                                    startPoint: .bottom,
                                    endPoint: .top
                                )
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: dynamicHeight)
                            .animation(.easeOut(duration: 0.08), value: audioManager.currentMeterLevel)
                    }
                }
                .frame(height: 46, alignment: .center)
                .padding(.vertical, 4)

                // Dedicated Alarm Volume Slider
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        Image(systemName: "speaker.fill")
                            .foregroundStyle(.white.opacity(0.6))
                        Slider(
                            value: Binding(
                                get: { Double(engine.settings.alarmVolume) },
                                set: { newVal in
                                    engine.settings.alarmVolume = Float(newVal)
                                    audioManager.updateLiveVolume(Float(newVal))
                                }
                            ),
                            in: 0.0...1.0
                        )
                        .tint(.cyan)
                        Image(systemName: "speaker.wave.3.fill")
                            .foregroundStyle(.cyan)
                    }

                    // Quick Volume Presets
                    HStack(spacing: 8) {
                        ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { level in
                            let isNear = abs(Double(engine.settings.alarmVolume) - level) < 0.04
                            Button {
                                engine.settings.alarmVolume = Float(level)
                                audioManager.updateLiveVolume(Float(level))
                            } label: {
                                Text("\(Int(level * 100))%")
                                    .font(.caption.bold())
                                    .foregroundStyle(isNear ? .black : .white.opacity(0.85))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(isNear ? Color.cyan : Color.white.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(GlassPressStyle())
                        }
                    }
                }

                // Test Volume Button
                LiquidGlassActionButton(
                    title: audioManager.playingSoundID != nil ? "Dừng Nghe Thử" : "Nghe Thử Âm Báo Hiện Tại",
                    icon: audioManager.playingSoundID != nil ? "stop.fill" : "play.fill",
                    tint: audioManager.playingSoundID != nil ? .orange : .cyan,
                    isProminent: true
                ) {
                    if audioManager.playingSoundID != nil {
                        audioManager.stopPlayback()
                    } else {
                        audioManager.playSound(
                            soundID: activeSoundID,
                            volume: engine.settings.alarmVolume,
                            fadeIn: false,
                            loop: false,
                            isAlarm: false,
                            haptics: engine.settings.enableHaptics
                        )
                    }
                }

                Divider().overlay(Color.white.opacity(0.12))

                // iPhone Hardware System Volume
                VStack(alignment: .leading, spacing: 6) {
                    Text("Âm lượng loa hệ thống iPhone")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.75))
                    SystemVolumeSliderView()
                        .frame(height: 30)
                }

                Divider().overlay(Color.white.opacity(0.12))

                // Alarm Behavior Toggles
                VStack(spacing: 12) {
                    Toggle(isOn: $engine.settings.autoStopAlarmEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tự tắt chuông sau thời gian cài đặt")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white)
                            Text(engine.settings.autoStopAlarmEnabled
                                 ? "Chuông chỉ kêu đúng \(engine.settings.alarmRingDurationSeconds) giây rồi tự động tắt"
                                 : "Kêu cho tới khi bạn tự bấm tắt")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                    }
                    .tint(.cyan)

                    if engine.settings.autoStopAlarmEnabled {
                        VStack(spacing: 10) {
                            HStack {
                                Text("Thời gian kêu báo thức")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.8))
                                Spacer()
                                Text("\(engine.settings.alarmRingDurationSeconds) giây")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.cyan)
                            }

                            Slider(
                                value: Binding(
                                    get: { Double(engine.settings.alarmRingDurationSeconds) },
                                    set: { engine.settings.alarmRingDurationSeconds = Int($0.rounded()) }
                                ),
                                in: 5...120,
                                step: 1
                            )
                            .tint(.cyan)

                            HStack(spacing: 8) {
                                ForEach([5, 15, 30, 60], id: \.self) { sec in
                                    let selected = (engine.settings.alarmRingDurationSeconds == sec)
                                    Button {
                                        engine.settings.alarmRingDurationSeconds = sec
                                    } label: {
                                        Text("\(sec)s")
                                            .font(.caption.bold())
                                            .foregroundStyle(selected ? .black : .white.opacity(0.85))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 7)
                                            .background(selected ? Color.cyan : Color.white.opacity(0.08), in: Capsule())
                                    }
                                    .buttonStyle(GlassPressStyle())
                                }
                            }
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.cyan.opacity(0.28), lineWidth: 0.9)
                        )
                    } else {
                        Toggle("Lặp chuông cho tới khi bấm tắt", isOn: $engine.settings.loopAlarmUntilDismissed)
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .tint(.cyan)
                    }

                    Toggle("Tăng dần âm lượng (Fade-in êm dịu)", isOn: $engine.settings.fadeInAlarm)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .tint(.cyan)

                    Toggle("Rung Haptic khi báo thức", isOn: $engine.settings.enableHaptics)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .tint(.cyan)
                }
            }
        }
    }

    // MARK: - Custom Sound Upload Card

    private var uploadCustomSoundCard: some View {
        LiquidGlassCard(cornerRadius: 24, padding: 16, accent: .blue) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.up.doc.fill")
                        .font(.title3)
                        .foregroundStyle(.cyan)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tải Âm Báo Tùy Chỉnh Lên")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text("Hỗ trợ MP3, M4A, WAV, AIFF từ ứng dụng Tệp (Files)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    Spacer()
                }

                LiquidGlassActionButton(
                    title: "Chọn Tệp Âm Thanh Từ Máy",
                    icon: "folder.badge.plus",
                    tint: Color(red: 0.24, green: 0.52, blue: 0.98),
                    isProminent: false
                ) {
                    showFileImporter = true
                }

                if let feedback = importFeedback ?? audioManager.lastErrorMessage {
                    Text(feedback)
                        .font(.caption)
                        .foregroundStyle(.cyan)
                }
            }
        }
    }

    // MARK: - Sound Library Card

    private var soundLibraryCard: some View {
        LiquidGlassCard(cornerRadius: 26, padding: 16, accent: .cyan) {
            VStack(spacing: 14) {
                Picker("Chọn pha", selection: $selectedTarget) {
                    ForEach(SoundTarget.allCases, id: \.self) { target in
                        Text(target.rawValue).tag(target)
                    }
                }
                .pickerStyle(.segmented)
                .colorScheme(.dark)

                VStack(spacing: 10) {
                    ForEach(audioManager.allSounds) { item in
                        let isSelected = (activeSoundID == item.id)
                        let isPlaying = (audioManager.playingSoundID == item.id)

                        HStack(spacing: 12) {
                            // Play/Stop Preview Button
                            Button {
                                if isPlaying {
                                    audioManager.stopPlayback()
                                } else {
                                    audioManager.playSound(
                                        soundID: item.id,
                                        volume: engine.settings.alarmVolume,
                                        fadeIn: false,
                                        loop: false,
                                        isAlarm: false,
                                        haptics: false
                                    )
                                }
                            } label: {
                                Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                                    .font(.system(size: 28))
                                    .foregroundStyle(isPlaying ? .orange : .cyan)
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(item.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    if item.isCustom {
                                        Text("TÙY CHỈNH")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.cyan)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.cyan.opacity(0.18), in: Capsule())
                                    }
                                }
                                Text(item.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.6))
                            }

                            Spacer()

                            if item.isCustom {
                                Button {
                                    audioManager.deleteCustomSound(item)
                                    if engine.settings.studyEndSoundID == item.id {
                                        engine.settings.studyEndSoundID = AlarmSoundItem.builtInSounds[0].id
                                    }
                                    if engine.settings.restEndSoundID == item.id {
                                        engine.settings.restEndSoundID = AlarmSoundItem.builtInSounds[2].id
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(.red.opacity(0.85))
                                        .padding(8)
                                }
                                .buttonStyle(.plain)
                            }

                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isSelected ? .cyan : .white.opacity(0.32))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isSelected ? Color.cyan.opacity(0.14) : Color.white.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(isSelected ? Color.cyan.opacity(0.6) : Color.white.opacity(0.10), lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            assignSound(item.id)
                        }
                    }
                }
            }
        }
    }

    private func assignSound(_ id: String) {
        if selectedTarget == .studyEnd {
            engine.settings.studyEndSoundID = id
        } else {
            engine.settings.restEndSoundID = id
        }
    }
}
