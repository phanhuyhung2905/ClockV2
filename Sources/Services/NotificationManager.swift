import Foundation
import UserNotifications

@MainActor
final class NotificationManager: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()
    private let maxBatchNotifications = 30

    override init() {
        super.init()
        center.delegate = self
        refreshAuthorizationStatus()
    }

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] _, _ in
            Task { @MainActor in
                self?.refreshAuthorizationStatus()
            }
        }
    }

    func refreshAuthorizationStatus() {
        center.getNotificationSettings { [weak self] settings in
            Task { @MainActor in
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    /// Schedules up to 30 consecutive phase transitions (15 full study-rest cycles) so alarms still fire
    /// accurately even if the user force-closes the app or disables Background Keep-Alive.
    func scheduleUpcomingCycleNotifications(
        startingPhase: TimerPhase,
        remainingInCurrentPhase: Int,
        studyDuration: Int,
        restDuration: Int,
        autoContinue: Bool,
        infiniteCycles: Bool,
        completedCycles: Int,
        targetCycles: Int,
        studySoundFileName: String?,
        restSoundFileName: String?,
        keepAliveSafetyOffset: TimeInterval
    ) {
        cancelTimerNotifications()
        guard remainingInCurrentPhase >= 1 else { return }

        var offset: TimeInterval = TimeInterval(remainingInCurrentPhase) + keepAliveSafetyOffset
        var phase = startingPhase
        var cyclesDone = completedCycles

        let limit = autoContinue ? maxBatchNotifications : 1

        for index in 0..<limit {
            let content = UNMutableNotificationContent()
            let soundFile: String?

            switch phase {
            case .study:
                cyclesDone += 1
                content.title = "Clock v2 · Hết giờ học! (Chu kỳ \(cyclesDone))"
                content.body = "Tuyệt vời! Đã hoàn thành phiên tập trung, đến giờ nghỉ ngơi rồi."
                soundFile = studySoundFileName
            case .rest:
                content.title = "Clock v2 · Hết giờ nghỉ!"
                content.body = "Sẵn sàng quay lại chu kỳ học tiếp theo nhé!"
                soundFile = restSoundFileName
            }

            if let soundFile {
                content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: soundFile))
            } else {
                content.sound = .default
            }
            content.interruptionLevel = .timeSensitive

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, offset), repeats: false)
            let req = UNNotificationRequest(identifier: "clock_v2_phase_\(index)", content: content, trigger: trigger)
            center.add(req)

            if !infiniteCycles && phase == .rest && cyclesDone >= targetCycles {
                break
            }

            phase = (phase == .study) ? .rest : .study
            let nextDuration = (phase == .study) ? max(60, studyDuration) : max(60, restDuration)
            offset += TimeInterval(nextDuration)
        }
    }

    /// Posts an immediate Lock Screen / banner alert without duplicating audio when Keep-Alive plays the custom alarm.
    func sendImmediateVisualBanner(finishedPhase: TimerPhase, completedCycles: Int) {
        let content = UNMutableNotificationContent()
        switch finishedPhase {
        case .study:
            content.title = "Clock v2 · Hết giờ học! (Chu kỳ \(completedCycles))"
            content.body = "Chuông báo tùy chỉnh đang phát · Chạm để mở app."
        case .rest:
            content.title = "Clock v2 · Hết giờ nghỉ!"
            content.body = "Đã đến giờ quay lại chu kỳ học tiếp theo!"
        }
        content.sound = nil
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.2, repeats: false)
        let req = UNNotificationRequest(identifier: "clock_v2_live_banner_\(UUID().uuidString.prefix(6))", content: content, trigger: trigger)
        center.add(req)
    }

    func scheduleStartReminder(at date: Date, soundFileName: String?) {
        center.removePendingNotificationRequests(withIdentifiers: ["clock_v2_scheduled_start"])
        let interval = date.timeIntervalSinceNow
        guard interval >= 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Clock v2 · Đến giờ học!"
        content.body = "Chu kỳ học 25-5 theo lịch hẹn của bạn đã sẵn sàng."
        if let soundFileName {
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: soundFileName))
        } else {
            content.sound = .default
        }
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: "clock_v2_scheduled_start", content: content, trigger: trigger)
        center.add(request)
    }

    func cancelTimerNotifications() {
        var ids = (0..<maxBatchNotifications).map { "clock_v2_phase_\($0)" }
        ids.append("clock_v2_phase_end")
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func cancelScheduledStartNotification() {
        center.removePendingNotificationRequests(withIdentifiers: ["clock_v2_scheduled_start"])
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }
}
