import Foundation
import SwiftUI

// MARK: - Timer Phase

enum TimerPhase: String, Codable, CaseIterable {
    case study
    case rest

    var title: String {
        switch self {
        case .study: return "Tập Trung Học"
        case .rest: return "Nghỉ Ngơi"
        }
    }

    var shortTitle: String {
        switch self {
        case .study: return "HỌC"
        case .rest: return "NGHỈ"
        }
    }

    var icon: String {
        switch self {
        case .study: return "bolt.fill"
        case .rest: return "leaf.fill"
        }
    }

    var primaryColor: Color {
        switch self {
        case .study: return Color(red: 0.13, green: 0.83, blue: 0.93) // Cyan Neon matching ZW logo
        case .rest: return Color(red: 0.20, green: 0.87, blue: 0.62)  // Mint Emerald
        }
    }

    var secondaryColor: Color {
        switch self {
        case .study: return Color(red: 0.24, green: 0.52, blue: 0.98) // Electric Azure
        case .rest: return Color(red: 0.08, green: 0.72, blue: 0.65)  // Teal
        }
    }
}

// MARK: - Presets

struct TimerPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let studyMinutes: Int
    let restMinutes: Int
    let subtitle: String

    static let defaults: [TimerPreset] = [
        TimerPreset(id: "25-5", name: "25 - 5", studyMinutes: 25, restMinutes: 5, subtitle: "Pomodoro chuẩn"),
        TimerPreset(id: "50-10", name: "50 - 10", studyMinutes: 50, restMinutes: 10, subtitle: "Học sâu"),
        TimerPreset(id: "45-15", name: "45 - 15", studyMinutes: 45, restMinutes: 15, subtitle: "Ôn thi"),
        TimerPreset(id: "15-3", name: "15 - 3", studyMinutes: 15, restMinutes: 3, subtitle: "Nhanh")
    ]
}

// MARK: - Alarm Sound Item

struct AlarmSoundItem: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    let fileName: String
    let isCustom: Bool
    var subtitle: String

    static let builtInSounds: [AlarmSoundItem] = [
        AlarmSoundItem(
            id: "builtin_crystal_chime",
            name: "Crystal Chime",
            fileName: "crystal_chime.wav",
            isCustom: false,
            subtitle: "Chuông pha lê trong trẻo"
        ),
        AlarmSoundItem(
            id: "builtin_zen_bell",
            name: "Zen Bell",
            fileName: "zen_bell.wav",
            isCustom: false,
            subtitle: "Chuông thiền nhẹ nhàng"
        ),
        AlarmSoundItem(
            id: "builtin_cyber_pulse",
            name: "Cyber Pulse",
            fileName: "cyber_pulse.wav",
            isCustom: false,
            subtitle: "Nhịp báo thức hiện đại"
        )
    ]
}

// MARK: - Clock Settings

struct ClockSettings: Codable {
    var studyMinutes: Int = 25
    var restMinutes: Int = 5
    var targetCycles: Int = 4
    var infiniteCycles: Bool = true
    var autoContinue: Bool = true
    var enableBackgroundKeepAlive: Bool = true
    var studyEndSoundID: String = "builtin_crystal_chime"
    var restEndSoundID: String = "builtin_cyber_pulse"
    var alarmVolume: Float = 0.85
    var fadeInAlarm: Bool = true
    var autoStopAlarmEnabled: Bool = true
    var alarmRingDurationSeconds: Int = 15
    var loopAlarmUntilDismissed: Bool = true
    var enableHaptics: Bool = true
    var scheduledStartEnabled: Bool = false
    var scheduledHour: Int = 20
    var scheduledMinute: Int = 0

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        studyMinutes = try c.decodeIfPresent(Int.self, forKey: .studyMinutes) ?? 25
        restMinutes = try c.decodeIfPresent(Int.self, forKey: .restMinutes) ?? 5
        targetCycles = try c.decodeIfPresent(Int.self, forKey: .targetCycles) ?? 4
        infiniteCycles = try c.decodeIfPresent(Bool.self, forKey: .infiniteCycles) ?? true
        autoContinue = try c.decodeIfPresent(Bool.self, forKey: .autoContinue) ?? true
        enableBackgroundKeepAlive = try c.decodeIfPresent(Bool.self, forKey: .enableBackgroundKeepAlive) ?? true
        studyEndSoundID = try c.decodeIfPresent(String.self, forKey: .studyEndSoundID) ?? "builtin_crystal_chime"
        restEndSoundID = try c.decodeIfPresent(String.self, forKey: .restEndSoundID) ?? "builtin_cyber_pulse"
        alarmVolume = try c.decodeIfPresent(Float.self, forKey: .alarmVolume) ?? 0.85
        fadeInAlarm = try c.decodeIfPresent(Bool.self, forKey: .fadeInAlarm) ?? true
        autoStopAlarmEnabled = try c.decodeIfPresent(Bool.self, forKey: .autoStopAlarmEnabled) ?? true
        alarmRingDurationSeconds = try c.decodeIfPresent(Int.self, forKey: .alarmRingDurationSeconds) ?? 15
        loopAlarmUntilDismissed = try c.decodeIfPresent(Bool.self, forKey: .loopAlarmUntilDismissed) ?? true
        enableHaptics = try c.decodeIfPresent(Bool.self, forKey: .enableHaptics) ?? true
        scheduledStartEnabled = try c.decodeIfPresent(Bool.self, forKey: .scheduledStartEnabled) ?? false
        scheduledHour = try c.decodeIfPresent(Int.self, forKey: .scheduledHour) ?? 20
        scheduledMinute = try c.decodeIfPresent(Int.self, forKey: .scheduledMinute) ?? 0
    }
}

// MARK: - Daily Study Record

struct DailyStudyRecord: Identifiable, Codable, Hashable {
    var id: String { dayKey }
    let dayKey: String // yyyy-MM-dd
    var studySeconds: Int
    var restSeconds: Int
    var completedCycles: Int

    var totalSeconds: Int {
        studySeconds + restSeconds
    }
}

// MARK: - Streak Milestone (3 - 10 - 30 - 300 days)

enum StreakMilestone: Int, CaseIterable, Identifiable, Codable {
    case days3 = 3
    case days10 = 10
    case days30 = 30
    case days300 = 300

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .days3: return "KHỞI HÀNH BỨT PHÁ"
        case .days10: return "NHỊP ĐIỆU BỀN BỈ"
        case .days30: return "KỶ LUẬT THÉP"
        case .days300: return "HUYỀN THOẠI TẬP TRUNG"
        }
    }

    var badgeLabel: String {
        switch self {
        case .days3: return "SPARK · 3 NGÀY"
        case .days10: return "PULSE · 10 NGÀY"
        case .days30: return "NOVA · 30 NGÀY"
        case .days300: return "ETERNAL · 300 NGÀY"
        }
    }

    var quote: String {
        switch self {
        case .days3: return "Ba ngày liên tiếp — thói quen vàng bắt đầu hình thành!"
        case .days10: return "Mười ngày kiên định — sự tập trung đã trở thành bản năng."
        case .days30: return "Một tháng không bỏ cuộc — bạn đã vượt xa phiên bản hôm qua."
        case .days300: return "Ba trăm ngày rực rỡ — đẳng cấp kỷ luật không thể ngăn cản!"
        }
    }

    var iconName: String {
        switch self {
        case .days3: return "flame.fill"
        case .days10: return "bolt.shield.fill"
        case .days30: return "crown.fill"
        case .days300: return "sparkles"
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .days3:
            return [Color(red: 0.06, green: 0.78, blue: 0.92), Color(red: 0.12, green: 0.36, blue: 0.95)]
        case .days10:
            return [Color(red: 0.32, green: 0.45, blue: 1.0), Color(red: 0.68, green: 0.28, blue: 0.98)]
        case .days30:
            return [Color(red: 0.99, green: 0.72, blue: 0.18), Color(red: 0.95, green: 0.35, blue: 0.22)]
        case .days300:
            return [Color(red: 0.15, green: 0.92, blue: 0.95), Color(red: 0.56, green: 0.38, blue: 1.0), Color(red: 0.98, green: 0.42, blue: 0.72)]
        }
    }

    var accentColor: Color {
        gradientColors.first ?? .cyan
    }
}

// MARK: - Quick PiP App Item

struct QuickAppItem: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var iconSystemName: String
    var urlScheme: String
    var fallbackWebURL: String
    var accentHex: String
    var isCustom: Bool

    static let presets: [QuickAppItem] = [
        QuickAppItem(
            id: "youtube",
            name: "YouTube",
            iconSystemName: "play.rectangle.fill",
            urlScheme: "youtube://",
            fallbackWebURL: "https://m.youtube.com",
            accentHex: "FF2D55",
            isCustom: false
        ),
        QuickAppItem(
            id: "safari",
            name: "Safari / Web",
            iconSystemName: "safari.fill",
            urlScheme: "https://www.google.com",
            fallbackWebURL: "https://www.google.com",
            accentHex: "0A84FF",
            isCustom: false
        ),
        QuickAppItem(
            id: "tiktok",
            name: "TikTok",
            iconSystemName: "music.note.tv.fill",
            urlScheme: "snssdk1233://",
            fallbackWebURL: "https://www.tiktok.com",
            accentHex: "22D3EE",
            isCustom: false
        ),
        QuickAppItem(
            id: "spotify",
            name: "Spotify",
            iconSystemName: "headphones",
            urlScheme: "spotify://",
            fallbackWebURL: "https://open.spotify.com",
            accentHex: "1DB954",
            isCustom: false
        ),
        QuickAppItem(
            id: "notion",
            name: "Notion",
            iconSystemName: "doc.text.fill",
            urlScheme: "notion://",
            fallbackWebURL: "https://www.notion.so",
            accentHex: "E5E7EB",
            isCustom: false
        ),
        QuickAppItem(
            id: "chatgpt",
            name: "ChatGPT",
            iconSystemName: "bubble.left.and.text.bubble.right.fill",
            urlScheme: "chatgpt://",
            fallbackWebURL: "https://chatgpt.com",
            accentHex: "10B981",
            isCustom: false
        ),
        QuickAppItem(
            id: "zalo",
            name: "Zalo",
            iconSystemName: "message.fill",
            urlScheme: "zalo://",
            fallbackWebURL: "https://chat.zalo.me",
            accentHex: "0068FF",
            isCustom: false
        ),
        QuickAppItem(
            id: "notes",
            name: "Ghi Chú",
            iconSystemName: "note.text",
            urlScheme: "mobilenotes://",
            fallbackWebURL: "https://www.icloud.com/notes",
            accentHex: "FBBF24",
            isCustom: false
        )
    ]
}

// MARK: - Formatting Helpers

enum TimeFormatters {
    static func mmss(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let hrs = clamped / 3600
        let mins = (clamped % 3600) / 60
        let secs = clamped % 60
        if hrs > 0 {
            return String(format: "%d:%02d:%02d", hrs, mins, secs)
        }
        return String(format: "%02d:%02d", mins, secs)
    }

    static func vietnameseDuration(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let hrs = clamped / 3600
        let mins = (clamped % 3600) / 60
        let secs = clamped % 60
        if hrs > 0 {
            return "\(hrs)g \(mins)p"
        } else if mins > 0 {
            return "\(mins)p \(secs)s"
        } else {
            return "\(secs) giây"
        }
    }

    static func cardDuration(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let hrs = clamped / 3600
        let mins = (clamped % 3600) / 60
        if hrs > 0 {
            return "\(hrs) giờ \(mins) phút"
        } else if mins > 0 {
            return "\(mins) phút"
        } else {
            return "\(clamped) giây"
        }
    }

    static func dayKey(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }
}

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r, g, b: UInt64
        switch clean.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (34, 211, 238)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}
