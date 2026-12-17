import Foundation
import Combine
import UIKit

@MainActor
final class TimerEngine: ObservableObject {
    @Published var settings: ClockSettings {
        didSet {
            saveSettings()
            if !isRunning && !isPaused {
                remainingSeconds = durationForPhase(currentPhase)
            }
            if isRunning {
                if settings.enableBackgroundKeepAlive {
                    audioManager.startBackgroundKeepAlive()
                } else {
                    audioManager.stopBackgroundKeepAlive()
                }
                scheduleCurrentPhaseNotification()
            }
            if settings.scheduledStartEnabled {
                scheduleAutoStartIfNeeded()
            } else {
                notificationManager.cancelScheduledStartNotification()
            }
        }
    }

    @Published private(set) var currentPhase: TimerPhase = .study
    @Published private(set) var remainingSeconds: Int = 25 * 60
    @Published private(set) var isRunning: Bool = false
    @Published private(set) var isPaused: Bool = false
    @Published private(set) var isRinging: Bool = false
    @Published private(set) var completedCyclesInSession: Int = 0
    @Published private(set) var sessionStudySeconds: Int = 0
    @Published private(set) var sessionRestSeconds: Int = 0
    @Published private(set) var phaseEndDate: Date? = nil
    @Published private(set) var statusBannerMessage: String? = nil

    let audioManager: AudioManager
    let notificationManager: NotificationManager
    let statsStore: StatsStore

    var onTickUpdate: (() -> Void)?

    private var tickTimer: Timer?
    private var lastTickDate: Date?
    private let settingsKey = "clock_v2_settings_v1"

    init(
        audioManager: AudioManager,
        notificationManager: NotificationManager,
        statsStore: StatsStore
    ) {
        self.audioManager = audioManager
        self.notificationManager = notificationManager
        self.statsStore = statsStore

        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(ClockSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = ClockSettings()
        }
        self.remainingSeconds = self.settings.studyMinutes * 60
        self.audioManager.onAlarmAutoStopped = { [weak self] in
            self?.isRinging = false
        }
    }

    // MARK: - Computed Properties

    var currentPhaseDuration: Int {
        durationForPhase(currentPhase)
    }

    var progress: Double {
        let total = max(1, currentPhaseDuration)
        let elapsed = total - remainingSeconds
        return max(0.0, min(1.0, Double(elapsed) / Double(total)))
    }

    var cycleDisplayText: String {
        let current = completedCyclesInSession + 1
        if settings.infiniteCycles {
            return "Chu kỳ \(current) · Lặp liên tục"
        } else {
            return "Chu kỳ \(min(current, settings.targetCycles)) / \(settings.targetCycles)"
        }
    }

    var estimatedEndTimeString: String? {
        guard let end = phaseEndDate, isRunning else { return nil }
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return fmt.string(from: end)
    }

    func durationForPhase(_ phase: TimerPhase) -> Int {
        switch phase {
        case .study: return max(1, settings.studyMinutes) * 60
        case .rest: return max(1, settings.restMinutes) * 60
        }
    }

    // MARK: - Controls

    func applyPreset(_ preset: TimerPreset) {
        settings.studyMinutes = preset.studyMinutes
        settings.restMinutes = preset.restMinutes
        if !isRunning {
            currentPhase = .study
            isPaused = false
            remainingSeconds = durationForPhase(.study)
        }
        triggerLightHaptic()
    }

    func toggleStartPause() {
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    func start() {
        stopRingingOnly()
        notificationManager.requestPermission()
        audioManager.configureAudioSessionForPlayback()

        if remainingSeconds <= 0 {
            remainingSeconds = durationForPhase(currentPhase)
        }

        isRunning = true
        isPaused = false
        let now = Date()
        lastTickDate = now
        phaseEndDate = now.addingTimeInterval(TimeInterval(remainingSeconds))

        if settings.enableBackgroundKeepAlive {
            audioManager.startBackgroundKeepAlive()
        } else {
            audioManager.stopBackgroundKeepAlive()
        }

        scheduleCurrentPhaseNotification()
        startTicker()
        triggerLightHaptic()
        onTickUpdate?()
    }

    func pause() {
        guard isRunning else { return }
        reconcileElapsedTime()
        isRunning = false
        isPaused = true
        phaseEndDate = nil
        lastTickDate = nil
        tickTimer?.invalidate()
        tickTimer = nil
        audioManager.stopBackgroundKeepAlive()
        notificationManager.cancelTimerNotifications()
        statsStore.save()
        triggerLightHaptic()
        onTickUpdate?()
    }

    func resetSession() {
        stopRingingOnly()
        audioManager.stopBackgroundKeepAlive()
        tickTimer?.invalidate()
        tickTimer = nil
        isRunning = false
        isPaused = false
        phaseEndDate = nil
        lastTickDate = nil
        currentPhase = .study
        remainingSeconds = durationForPhase(.study)
        completedCyclesInSession = 0
        sessionStudySeconds = 0
        sessionRestSeconds = 0
        statusBannerMessage = nil
        notificationManager.cancelTimerNotifications()
        statsStore.save()
        triggerLightHaptic()
        onTickUpdate?()
    }

    func skipPhase() {
        stopRingingOnly()
        if isRunning {
            reconcileElapsedTime()
        }
        advanceToNextPhase(autoStart: isRunning)
        triggerLightHaptic()
        onTickUpdate?()
    }

    func dismissAlarmAndContinue() {
        stopRingingOnly()
        if !isRunning && settings.autoContinue {
            start()
        }
        triggerLightHaptic()
    }

    func stopRingingOnly() {
        if isRinging {
            isRinging = false
            audioManager.stopPlayback()
        }
    }

    func handleSceneDidBecomeActive() {
        if isRunning {
            reconcileElapsedTime()
        }
        checkScheduledStartTrigger()
        onTickUpdate?()
    }

    func handleSceneDidEnterBackground() {
        statsStore.save()
        if isRunning {
            if settings.enableBackgroundKeepAlive {
                audioManager.startBackgroundKeepAlive()
            }
            scheduleCurrentPhaseNotification()
        }
    }

    // MARK: - Internal Tick & Phase Engine

    private func startTicker() {
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.handleTick()
            }
        }
        if let tickTimer {
            RunLoop.main.add(tickTimer, forMode: .common)
        }
    }

    private func handleTick() {
        guard isRunning else {
            checkScheduledStartTrigger()
            return
        }
        reconcileElapsedTime()
        onTickUpdate?()
    }

    /// Drift-free reconciliation using wall-clock Date so backgrounding never loses study/rest seconds.
    private func reconcileElapsedTime() {
        guard isRunning, let last = lastTickDate else { return }
        let now = Date()
        let delta = Int(now.timeIntervalSince(last))
        guard delta >= 1 else { return }

        lastTickDate = last.addingTimeInterval(TimeInterval(delta))

        var secondsLeftToDistribute = delta
        while secondsLeftToDistribute > 0 && isRunning {
            if secondsLeftToDistribute < remainingSeconds {
                creditSeconds(secondsLeftToDistribute, for: currentPhase)
                remainingSeconds -= secondsLeftToDistribute
                secondsLeftToDistribute = 0
            } else {
                let consumed = remainingSeconds
                creditSeconds(consumed, for: currentPhase)
                secondsLeftToDistribute -= consumed
                remainingSeconds = 0
                handlePhaseCompleted(wasBackgroundCatchUp: secondsLeftToDistribute > 2)
            }
        }
    }

    private func creditSeconds(_ sec: Int, for phase: TimerPhase) {
        guard sec > 0 else { return }
        switch phase {
        case .study:
            sessionStudySeconds += sec
        case .rest:
            sessionRestSeconds += sec
        }
        statsStore.recordElapsed(seconds: sec, phase: phase)
    }

    private func handlePhaseCompleted(wasBackgroundCatchUp: Bool) {
        let finishedPhase = currentPhase

        if finishedPhase == .study {
            completedCyclesInSession += 1
            statsStore.recordCycleCompleted()
        }

        // Play alarm sound if not catching up stale past phases
        if !wasBackgroundCatchUp {
            // Cancel fallback notification for this phase immediately so iOS sound does not double-ring
            notificationManager.cancelTimerNotifications()

            let soundID = finishedPhase == .study ? settings.studyEndSoundID : settings.restEndSoundID
            isRinging = true
            let autoStopLimit: TimeInterval? = settings.autoStopAlarmEnabled
                ? TimeInterval(max(3, settings.alarmRingDurationSeconds))
                : nil
            audioManager.playSound(
                soundID: soundID,
                volume: settings.alarmVolume,
                fadeIn: settings.fadeInAlarm,
                loop: settings.autoStopAlarmEnabled ? true : settings.loopAlarmUntilDismissed,
                isAlarm: true,
                haptics: settings.enableHaptics,
                autoStopAfter: autoStopLimit
            )

            // If running in background via Keep-Alive, also light up Lock Screen with a visual banner
            if UIApplication.shared.applicationState != .active {
                notificationManager.sendImmediateVisualBanner(
                    finishedPhase: finishedPhase,
                    completedCycles: completedCyclesInSession
                )
            }
        }

        // Check if target finite cycles reached after finishing rest (or last study)
        if !settings.infiniteCycles && finishedPhase == .rest && completedCyclesInSession >= settings.targetCycles {
            isRunning = false
            isPaused = false
            phaseEndDate = nil
            lastTickDate = nil
            tickTimer?.invalidate()
            tickTimer = nil
            currentPhase = .study
            remainingSeconds = durationForPhase(.study)
            statusBannerMessage = "Hoàn thành toàn bộ \(settings.targetCycles) chu kỳ học!"
            audioManager.stopBackgroundKeepAlive()
            notificationManager.cancelTimerNotifications()
            statsStore.save()
            return
        }

        advanceToNextPhase(autoStart: settings.autoContinue)
    }

    private func advanceToNextPhase(autoStart: Bool) {
        currentPhase = (currentPhase == .study) ? .rest : .study
        remainingSeconds = durationForPhase(currentPhase)
        statusBannerMessage = (currentPhase == .rest)
            ? "Đang bước vào \(settings.restMinutes) phút nghỉ ngơi"
            : "Bắt đầu phiên học \(settings.studyMinutes) phút mới"

        if autoStart {
            let now = Date()
            isRunning = true
            isPaused = false
            lastTickDate = now
            phaseEndDate = now.addingTimeInterval(TimeInterval(remainingSeconds))
            if settings.enableBackgroundKeepAlive {
                audioManager.startBackgroundKeepAlive()
            }
            scheduleCurrentPhaseNotification()
            if tickTimer == nil {
                startTicker()
            }
        } else {
            isRunning = false
            isPaused = true
            phaseEndDate = nil
            lastTickDate = nil
            tickTimer?.invalidate()
            tickTimer = nil
            audioManager.stopBackgroundKeepAlive()
            notificationManager.cancelTimerNotifications()
        }
    }

    private func scheduleCurrentPhaseNotification() {
        let studySound = audioManager.notificationSoundFileName(for: settings.studyEndSoundID)
        let restSound = audioManager.notificationSoundFileName(for: settings.restEndSoundID)
        // Add tiny 1.5s fallback offset when Keep-Alive is active so live audio cancels it before double-ringing,
        // while still firing reliably if the user swipes up to force-quit the app.
        let safetyOffset: TimeInterval = settings.enableBackgroundKeepAlive ? 1.5 : 0.0
        notificationManager.scheduleUpcomingCycleNotifications(
            startingPhase: currentPhase,
            remainingInCurrentPhase: remainingSeconds,
            studyDuration: durationForPhase(.study),
            restDuration: durationForPhase(.rest),
            autoContinue: settings.autoContinue,
            infiniteCycles: settings.infiniteCycles,
            completedCycles: completedCyclesInSession,
            targetCycles: settings.targetCycles,
            studySoundFileName: studySound,
            restSoundFileName: restSound,
            keepAliveSafetyOffset: safetyOffset
        )
    }

    // MARK: - Scheduled Auto-Start Alarm

    var nextScheduledStartDate: Date? {
        guard settings.scheduledStartEnabled else { return nil }
        let cal = Calendar.current
        let now = Date()
        var comps = cal.dateComponents([.year, .month, .day], from: now)
        comps.hour = settings.scheduledHour
        comps.minute = settings.scheduledMinute
        comps.second = 0
        guard let candidate = cal.date(from: comps) else { return nil }
        if candidate > now {
            return candidate
        }
        return cal.date(byAdding: .day, value: 1, to: candidate)
    }

    private func scheduleAutoStartIfNeeded() {
        guard let target = nextScheduledStartDate else { return }
        let notifSound = audioManager.notificationSoundFileName(for: settings.restEndSoundID)
        notificationManager.scheduleStartReminder(at: target, soundFileName: notifSound)
    }

    private func checkScheduledStartTrigger() {
        guard settings.scheduledStartEnabled, !isRunning else { return }
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute, .second], from: Date())
        if comps.hour == settings.scheduledHour && comps.minute == settings.scheduledMinute && (comps.second ?? 0) < 5 {
            settings.scheduledStartEnabled = false
            start()
        }
    }

    // MARK: - Persistence & Haptics

    private func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }

    private func triggerLightHaptic() {
        guard settings.enableHaptics else { return }
        let gen = UIImpactFeedbackGenerator(style: .medium)
        gen.impactOccurred()
    }
}
