import SwiftUI

struct RootTabView: View {
    @ObservedObject var engine: TimerEngine
    @ObservedObject var audioManager: AudioManager
    @ObservedObject var notificationManager: NotificationManager
    @ObservedObject var statsStore: StatsStore
    @ObservedObject var pipManager: PiPTimerManager

    @State private var selectedTab: ClockTab = .timer

    var body: some View {
        ZStack(alignment: .bottom) {
            // Persistent Liquid Glass animated background
            LiquidGlassBackground(phase: engine.currentPhase)

            // Persistent 1x1 hidden AVSampleBufferDisplayLayer host so native PiP stays alive across all tabs
            PiPLayerHostView(displayLayer: pipManager.displayLayer)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)

            // Main Content
            Group {
                switch selectedTab {
                case .timer:
                    TimerView(
                        engine: engine,
                        stats: statsStore,
                        pipManager: pipManager,
                        selectedTab: $selectedTab
                    )
                case .audio:
                    SoundVolumeView(
                        engine: engine,
                        audioManager: audioManager
                    )
                case .pip:
                    PiPLauncherView(
                        engine: engine,
                        pipManager: pipManager
                    )
                case .stats:
                    StatsStreakView(stats: statsStore)
                case .menu:
                    MenuSettingsView(
                        engine: engine,
                        stats: statsStore,
                        pipManager: pipManager,
                        notificationManager: notificationManager,
                        selectedTab: $selectedTab
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Floating Liquid Glass Menu Tab Bar
            LiquidGlassTabBar(
                selectedTab: $selectedTab,
                accentColor: engine.currentPhase.primaryColor
            )
        }
        .preferredColorScheme(.dark)
        // Automatic Streak Milestone Celebration Popup (3 / 10 / 30 / 300 days)
        .sheet(item: $statsStore.pendingMilestoneToCelebrate) { milestone in
            MilestonePosterSheet(
                milestone: milestone,
                totalStudySeconds: statsStore.totalStudySeconds,
                totalRestSeconds: statsStore.totalRestSeconds,
                isUnlocked: true
            ) {
                statsStore.markMilestoneCelebrated(milestone)
            }
        }
    }
}
