import Foundation
import AVFoundation
import UIKit

@MainActor
final class AudioManager: NSObject, ObservableObject {
    @Published private(set) var customSounds: [AlarmSoundItem] = []
    @Published private(set) var playingSoundID: String? = nil
    @Published private(set) var isAlarmPlaying: Bool = false
    @Published private(set) var isBackgroundKeepAliveActive: Bool = false
    @Published private(set) var currentMeterLevel: Float = 0.0
    @Published var lastErrorMessage: String? = nil

    private var player: AVAudioPlayer?
    private var keepAlivePlayer: AVAudioPlayer?
    private var shouldMaintainKeepAlive: Bool = false
    private var interruptionObserver: NSObjectProtocol?
    private var meterTimer: Timer?
    private var fadeTimer: Timer?
    private var autoStopTimer: Timer?
    var onAlarmAutoStopped: (() -> Void)?
    private var fadeCurrentStep: Int = 0
    private var fadeTotalSteps: Int = 22
    private var fadeStartVolume: Float = 0.1
    private var fadeTargetVolume: Float = 0.85
    private let metadataKey = "clock_v2_custom_sounds_v1"

    var allSounds: [AlarmSoundItem] {
        AlarmSoundItem.builtInSounds + customSounds
    }

    override init() {
        super.init()
        loadCustomSoundsMetadata()
        ensureDirectoriesExist()
        syncBuiltInSoundsToLibrary()
        observeAudioInterruptions()
    }

    deinit {
        if let observer = interruptionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func observeAudioInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let info = notification.userInfo,
                  let typeVal = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else {
                return
            }
            if type == .ended {
                Task { @MainActor in
                    guard let self, self.shouldMaintainKeepAlive else { return }
                    self.startBackgroundKeepAlive()
                }
            }
        }
    }

    // MARK: - Background Keep-Alive (Runs Timer & Custom Alarms When App Exits / Screen Locks)

    func startBackgroundKeepAlive() {
        shouldMaintainKeepAlive = true
        configureAudioSessionForPlayback()

        if let existing = keepAlivePlayer, existing.isPlaying {
            isBackgroundKeepAliveActive = true
            return
        }

        let url = Bundle.main.url(forResource: "silence_keepalive", withExtension: "wav")
            ?? Bundle.main.url(forResource: "silence_keepalive", withExtension: "wav", subdirectory: "Sounds")

        guard let keepAliveURL = url else {
            isBackgroundKeepAliveActive = false
            return
        }

        do {
            let silentPlayer = try AVAudioPlayer(contentsOf: keepAliveURL)
            silentPlayer.numberOfLoops = -1
            silentPlayer.volume = 0.01 // Pure digital zero PCM samples; inaudible while keeping iOS audio session active
            silentPlayer.prepareToPlay()
            if silentPlayer.play() {
                keepAlivePlayer = silentPlayer
                isBackgroundKeepAliveActive = true
            }
        } catch {
            isBackgroundKeepAliveActive = false
        }
    }

    func stopBackgroundKeepAlive() {
        shouldMaintainKeepAlive = false
        keepAlivePlayer?.stop()
        keepAlivePlayer = nil
        isBackgroundKeepAliveActive = false
    }

    // MARK: - Directories

    private var customSoundsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("CustomSounds", isDirectory: true)
    }

    private var librarySoundsDirectory: URL {
        let lib = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        return lib.appendingPathComponent("Sounds", isDirectory: true)
    }

    private func ensureDirectoriesExist() {
        let fm = FileManager.default
        try? fm.createDirectory(at: customSoundsDirectory, withIntermediateDirectories: true)
        try? fm.createDirectory(at: librarySoundsDirectory, withIntermediateDirectories: true)
    }

    /// Copies built-in WAV files into Library/Sounds so UNNotificationSound can find them reliably.
    private func syncBuiltInSoundsToLibrary() {
        let fm = FileManager.default
        for item in AlarmSoundItem.builtInSounds {
            guard let bundleURL = urlForSound(item) else { continue }
            let dest = librarySoundsDirectory.appendingPathComponent(item.fileName)
            if !fm.fileExists(atPath: dest.path) {
                try? fm.copyItem(at: bundleURL, to: dest)
            }
        }
    }

    // MARK: - Sound Lookup

    func sound(for id: String) -> AlarmSoundItem {
        allSounds.first(where: { $0.id == id }) ?? AlarmSoundItem.builtInSounds[0]
    }

    func urlForSound(_ item: AlarmSoundItem) -> URL? {
        if item.isCustom {
            let fileURL = customSoundsDirectory.appendingPathComponent(item.fileName)
            return FileManager.default.fileExists(atPath: fileURL.path) ? fileURL : nil
        } else {
            let nameNoExt = (item.fileName as NSString).deletingPathExtension
            let ext = (item.fileName as NSString).pathExtension
            if let direct = Bundle.main.url(forResource: nameNoExt, withExtension: ext) {
                return direct
            }
            return Bundle.main.url(forResource: nameNoExt, withExtension: ext, subdirectory: "Sounds")
        }
    }

    /// Returns a sound filename usable by UNNotificationSound if compatible (.wav, .caf, .aiff, .m4a).
    func notificationSoundFileName(for soundID: String) -> String? {
        let item = sound(for: soundID)
        let ext = (item.fileName as NSString).pathExtension.lowercased()
        let allowed = ["wav", "caf", "aiff", "aif", "m4a"]
        guard allowed.contains(ext) else { return nil }
        let libFile = librarySoundsDirectory.appendingPathComponent(item.fileName)
        if FileManager.default.fileExists(atPath: libFile.path) {
            return item.fileName
        }
        return item.isCustom ? nil : item.fileName
    }

    // MARK: - Import Custom Audio File

    func importCustomSound(from sourceURL: URL) -> AlarmSoundItem? {
        ensureDirectoriesExist()
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let originalName = sourceURL.deletingPathExtension().lastPathComponent
        let ext = sourceURL.pathExtension.isEmpty ? "m4a" : sourceURL.pathExtension.lowercased()
        let uniqueID = "custom_\(UUID().uuidString.prefix(8))"
        let safeFileName = "\(uniqueID).\(ext)"
        let destURL = customSoundsDirectory.appendingPathComponent(safeFileName)

        do {
            if FileManager.default.fileExists(atPath: destURL.path) {
                try FileManager.default.removeItem(at: destURL)
            }
            try FileManager.default.copyItem(at: sourceURL, to: destURL)

            // Validate playable audio
            let testPlayer = try AVAudioPlayer(contentsOf: destURL)
            let durSec = Int(testPlayer.duration.rounded())
            let subtitle = "Tệp tùy chỉnh · \(durSec)s · .\(ext.uppercased())"

            // Also copy into Library/Sounds if supported by iOS Local Notifications
            let notifAllowed = ["wav", "caf", "aiff", "aif", "m4a"]
            if notifAllowed.contains(ext) {
                let libDest = librarySoundsDirectory.appendingPathComponent(safeFileName)
                if FileManager.default.fileExists(atPath: libDest.path) {
                    try? FileManager.default.removeItem(at: libDest)
                }
                try? FileManager.default.copyItem(at: destURL, to: libDest)
            }

            let newItem = AlarmSoundItem(
                id: uniqueID,
                name: originalName.isEmpty ? "Âm báo tùy chỉnh" : originalName,
                fileName: safeFileName,
                isCustom: true,
                subtitle: subtitle
            )
            customSounds.insert(newItem, at: 0)
            saveCustomSoundsMetadata()
            lastErrorMessage = nil
            return newItem
        } catch {
            lastErrorMessage = "Không thể nhập tệp âm thanh: \(error.localizedDescription)"
            return nil
        }
    }

    func deleteCustomSound(_ item: AlarmSoundItem) {
        guard item.isCustom else { return }
        if playingSoundID == item.id {
            stopPlayback()
        }
        let docURL = customSoundsDirectory.appendingPathComponent(item.fileName)
        let libURL = librarySoundsDirectory.appendingPathComponent(item.fileName)
        try? FileManager.default.removeItem(at: docURL)
        try? FileManager.default.removeItem(at: libURL)
        customSounds.removeAll { $0.id == item.id }
        saveCustomSoundsMetadata()
    }

    // MARK: - Playback & Volume Control

    func configureAudioSessionForPlayback() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            lastErrorMessage = "Lỗi cấu hình âm thanh: \(error.localizedDescription)"
        }
    }

    func playSound(
        soundID: String,
        volume: Float,
        fadeIn: Bool,
        loop: Bool,
        isAlarm: Bool,
        haptics: Bool,
        autoStopAfter: TimeInterval? = nil
    ) {
        stopPlayback()
        configureAudioSessionForPlayback()

        let item = sound(for: soundID)
        guard let url = urlForSound(item) else {
            lastErrorMessage = "Không tìm thấy tệp âm thanh \(item.name)"
            return
        }

        do {
            let avPlayer = try AVAudioPlayer(contentsOf: url)
            avPlayer.delegate = self
            avPlayer.isMeteringEnabled = true
            let shouldLoop = loop || (autoStopAfter != nil)
            avPlayer.numberOfLoops = shouldLoop ? -1 : 0
            let targetVol = max(0.0, min(1.0, volume))
            avPlayer.volume = fadeIn ? min(0.15, targetVol) : targetVol
            avPlayer.prepareToPlay()
            avPlayer.play()

            self.player = avPlayer
            self.playingSoundID = item.id
            self.isAlarmPlaying = isAlarm

            if fadeIn && targetVol > 0.15 {
                startFadeIn(targetVolume: targetVol, duration: 2.2)
            }
            startMetering()

            if let limit = autoStopAfter, limit > 0 {
                let timer = Timer.scheduledTimer(withTimeInterval: limit, repeats: false) { [weak self] _ in
                    Task { @MainActor in
                        guard let self else { return }
                        self.stopPlayback()
                        self.onAlarmAutoStopped?()
                    }
                }
                RunLoop.main.add(timer, forMode: .common)
                self.autoStopTimer = timer
            }

            if haptics {
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(isAlarm ? .success : .warning)
            }
        } catch {
            lastErrorMessage = "Không thể phát âm thanh: \(error.localizedDescription)"
        }
    }

    func updateLiveVolume(_ newVolume: Float) {
        let clamped = max(0.0, min(1.0, newVolume))
        fadeTimer?.invalidate()
        fadeTimer = nil
        player?.volume = clamped
    }

    func stopPlayback() {
        autoStopTimer?.invalidate()
        autoStopTimer = nil
        fadeTimer?.invalidate()
        fadeTimer = nil
        meterTimer?.invalidate()
        meterTimer = nil
        player?.stop()
        player = nil
        playingSoundID = nil
        isAlarmPlaying = false
        currentMeterLevel = 0.0
    }

    private func startFadeIn(targetVolume: Float, duration: TimeInterval) {
        fadeTimer?.invalidate()
        fadeTotalSteps = 22
        fadeCurrentStep = 0
        fadeStartVolume = player?.volume ?? 0.1
        fadeTargetVolume = targetVolume
        let interval = duration / Double(fadeTotalSteps)
        fadeTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self, let p = self.player else {
                    timer.invalidate()
                    return
                }
                self.fadeCurrentStep += 1
                let progress = min(1.0, Float(self.fadeCurrentStep) / Float(self.fadeTotalSteps))
                p.volume = self.fadeStartVolume + (self.fadeTargetVolume - self.fadeStartVolume) * progress
                if self.fadeCurrentStep >= self.fadeTotalSteps {
                    timer.invalidate()
                    self.fadeTimer = nil
                }
            }
        }
    }

    private func startMetering() {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let p = self.player, p.isPlaying else {
                    self?.currentMeterLevel = 0.0
                    return
                }
                p.updateMeters()
                let power = p.averagePower(forChannel: 0) // -160...0 dB
                let normalized = max(0.0, min(1.0, (power + 50.0) / 50.0))
                self.currentMeterLevel = normalized
            }
        }
    }

    // MARK: - Persistence

    private func saveCustomSoundsMetadata() {
        if let data = try? JSONEncoder().encode(customSounds) {
            UserDefaults.standard.set(data, forKey: metadataKey)
        }
    }

    private func loadCustomSoundsMetadata() {
        guard let data = UserDefaults.standard.data(forKey: metadataKey),
              let items = try? JSONDecoder().decode([AlarmSoundItem].self, from: data) else {
            return
        }
        // Keep only files that still exist on disk
        customSounds = items.filter {
            FileManager.default.fileExists(atPath: customSoundsDirectory.appendingPathComponent($0.fileName).path)
        }
    }
}

extension AudioManager: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.stopPlayback()
        }
    }
}
