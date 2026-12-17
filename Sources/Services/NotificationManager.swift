import Foundation
import UserNotifications

@MainActor
final class NotificationManager: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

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

    func schedulePhaseEndNotification(
        phase: TimerPhase,
        inSeconds seconds: TimeInterval,
        soundFileName: String?
    ) {
        cancelTimerNotifications()
        guard seconds >= 1 else { return }

        let content = UNMutableNotificationContent()
        switch phase {
        case .study:
            content.title = "Clock v2 · Hết giờ học!"
            content.body = "Tuyệt vời! Đã hoàn thành phiên tập trung, đến giờ nghỉ ngơi rồi."
        case .rest:
            content.title = "Clock v2 · Hết giờ nghỉ!"
            content.body = "Sẵn sàng quay lại chu kỳ học tiếp theo nhé!"
        }

        if let soundFileName {
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: soundFileName))
        } else {
            content.sound = .default
        }
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: "clock_v2_phase_end", content: content, trigger: trigger)
        center.add(request)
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
        center.removePendingNotificationRequests(withIdentifiers: ["clock_v2_phase_end"])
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
        // When app is active in foreground, AudioManager plays the alarm with custom volume slider
        completionHandler([.banner, .list])
    }
}
