import SwiftUI

@main
struct ClockV2App: App {
    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var audioManager: AudioManager
    @StateObject private var notificationManager: NotificationManager
    @StateObject private var statsStore: StatsStore
    @StateObject private var timerEngine: TimerEngine
    @StateObject private var pipManager: PiPTimerManager

    init() {
        let audio = AudioManager()
        let notif = NotificationManager()
        let stats = StatsStore()
        let engine = TimerEngine(audioManager: audio, notificationManager: notif, statsStore: stats)
        let pip = PiPTimerManager()
        pip.bind(to: engine)

        _audioManager = StateObject(wrappedValue: audio)
        _notificationManager = StateObject(wrappedValue: notif)
        _statsStore = StateObject(wrappedValue: stats)
        _timerEngine = StateObject(wrappedValue: engine)
        _pipManager = StateObject(wrappedValue: pip)
    }

    var body: some Scene {
        WindowGroup {
            RootTabView(
                engine: timerEngine,
                audioManager: audioManager,
                notificationManager: notificationManager,
                statsStore: statsStore,
                pipManager: pipManager
            )
            .onAppear {
                notificationManager.refreshAuthorizationStatus()
                pipManager.bind(to: timerEngine)
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .active:
                    timerEngine.handleSceneDidBecomeActive()
                    notificationManager.refreshAuthorizationStatus()
                case .background:
                    timerEngine.handleSceneDidEnterBackground()
                default:
                    break
                }
            }
        }
    }
}
