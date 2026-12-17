import Foundation

private struct PersistedStatsData: Codable {
    var recordsByDay: [String: DailyStudyRecord] = [:]
    var celebratedMilestones: Set<Int> = []
    var bestStreak: Int = 0
}

@MainActor
final class StatsStore: ObservableObject {
    @Published private(set) var recordsByDay: [String: DailyStudyRecord] = [:]
    @Published private(set) var celebratedMilestones: Set<Int> = []
    @Published private(set) var bestStreak: Int = 0
    @Published var pendingMilestoneToCelebrate: StreakMilestone? = nil

    private var unsavedTicks: Int = 0

    private var storageURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("clock_v2_stats_v1.json")
    }

    init() {
        load()
    }

    // MARK: - Computed Metrics

    var todayKey: String {
        TimeFormatters.dayKey(for: Date())
    }

    var todayRecord: DailyStudyRecord {
        recordsByDay[todayKey] ?? DailyStudyRecord(dayKey: todayKey, studySeconds: 0, restSeconds: 0, completedCycles: 0)
    }

    var totalStudySeconds: Int {
        recordsByDay.values.reduce(0) { $0 + $1.studySeconds }
    }

    var totalRestSeconds: Int {
        recordsByDay.values.reduce(0) { $0 + $1.restSeconds }
    }

    var totalCompletedCycles: Int {
        recordsByDay.values.reduce(0) { $0 + $1.completedCycles }
    }

    var focusPercentage: Int {
        let total = totalStudySeconds + totalRestSeconds
        guard total > 0 else { return 0 }
        return Int((Double(totalStudySeconds) / Double(total) * 100.0).rounded())
    }

    /// Consecutive days with active timer usage (study or rest > 0 seconds).
    var currentStreak: Int {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: Date())
        var streak = 0

        let hasTodayActivity = (recordsByDay[TimeFormatters.dayKey(for: today)]?.totalSeconds ?? 0) > 0
        var checkDate: Date
        if hasTodayActivity {
            checkDate = today
        } else {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: today),
                  (recordsByDay[TimeFormatters.dayKey(for: yesterday)]?.totalSeconds ?? 0) > 0 else {
                return 0
            }
            checkDate = yesterday
        }

        while true {
            let key = TimeFormatters.dayKey(for: checkDate)
            if let rec = recordsByDay[key], rec.totalSeconds > 0 {
                streak += 1
                guard let prev = cal.date(byAdding: .day, value: -1, to: checkDate) else { break }
                checkDate = prev
            } else {
                break
            }
        }
        return streak
    }

    var nextMilestone: StreakMilestone? {
        StreakMilestone.allCases.first(where: { $0.rawValue > currentStreak })
    }

    var last7Days: [(label: String, record: DailyStudyRecord, isToday: Bool)] {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: Date())
        let weekdayFmt = DateFormatter()
        weekdayFmt.locale = Locale(identifier: "vi_VN")
        weekdayFmt.dateFormat = "E"

        return (0..<7).reversed().compactMap { offset in
            guard let date = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = TimeFormatters.dayKey(for: date)
            let rec = recordsByDay[key] ?? DailyStudyRecord(dayKey: key, studySeconds: 0, restSeconds: 0, completedCycles: 0)
            let label = offset == 0 ? "Nay" : weekdayFmt.string(from: date)
            return (label: label, record: rec, isToday: offset == 0)
        }
    }

    // MARK: - Recording Study & Rest Time

    /// Records elapsed seconds starting right from when the timer is turned on.
    func recordElapsed(seconds: Int, phase: TimerPhase) {
        guard seconds > 0 else { return }
        let key = todayKey
        var rec = recordsByDay[key] ?? DailyStudyRecord(dayKey: key, studySeconds: 0, restSeconds: 0, completedCycles: 0)
        switch phase {
        case .study:
            rec.studySeconds += seconds
        case .rest:
            rec.restSeconds += seconds
        }
        recordsByDay[key] = rec

        updateStreakAndMilestones()

        unsavedTicks += seconds
        if unsavedTicks >= 10 {
            save()
            unsavedTicks = 0
        }
    }

    func recordCycleCompleted() {
        let key = todayKey
        var rec = recordsByDay[key] ?? DailyStudyRecord(dayKey: key, studySeconds: 0, restSeconds: 0, completedCycles: 0)
        rec.completedCycles += 1
        recordsByDay[key] = rec
        updateStreakAndMilestones()
        save()
    }

    func markMilestoneCelebrated(_ milestone: StreakMilestone) {
        celebratedMilestones.insert(milestone.rawValue)
        if pendingMilestoneToCelebrate == milestone {
            pendingMilestoneToCelebrate = nil
        }
        save()
    }

    func isMilestoneUnlocked(_ milestone: StreakMilestone) -> Bool {
        max(currentStreak, bestStreak) >= milestone.rawValue
    }

    private func updateStreakAndMilestones() {
        let streak = currentStreak
        if streak > bestStreak {
            bestStreak = streak
        }
        for milestone in StreakMilestone.allCases {
            if streak >= milestone.rawValue && !celebratedMilestones.contains(milestone.rawValue) {
                pendingMilestoneToCelebrate = milestone
                break
            }
        }
    }

    func resetAllStats() {
        recordsByDay = [:]
        celebratedMilestones = []
        bestStreak = 0
        pendingMilestoneToCelebrate = nil
        save()
    }

    // MARK: - Persistence

    func save() {
        let payload = PersistedStatsData(
            recordsByDay: recordsByDay,
            celebratedMilestones: celebratedMilestones,
            bestStreak: bestStreak
        )
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let payload = try? JSONDecoder().decode(PersistedStatsData.self, from: data) else {
            return
        }
        recordsByDay = payload.recordsByDay
        celebratedMilestones = payload.celebratedMilestones
        bestStreak = payload.bestStreak
    }
}
