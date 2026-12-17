import Foundation
import AVFoundation
import AVKit
import CoreMedia
import CoreVideo
import CoreGraphics
import UIKit
import SwiftUI

struct PiPTimerSnapshot {
    let timeText: String
    let phaseTitle: String
    let cycleText: String
    let progress: Double
    let isStudy: Bool
    let isRunning: Bool
    let studyTotalText: String
}

@MainActor
final class PiPTimerManager: NSObject, ObservableObject {
    @Published private(set) var isPiPActive: Bool = false
    @Published private(set) var isPiPPossible: Bool = false
    @Published private(set) var isPiPSupported: Bool = AVPictureInPictureController.isPictureInPictureSupported()
    @Published var customApps: [QuickAppItem] = []
    @Published var statusNote: String? = nil

    let displayLayer = AVSampleBufferDisplayLayer()

    private var pipController: AVPictureInPictureController?
    private var possibleObservation: NSKeyValueObservation?
    private var activeObservation: NSKeyValueObservation?
    private var refreshTimer: Timer?
    private var lastSnapshot: PiPTimerSnapshot
    private weak var timerEngine: TimerEngine?
    private let customAppsKey = "clock_v2_custom_pip_apps_v1"

    var allApps: [QuickAppItem] {
        QuickAppItem.presets + customApps
    }

    override init() {
        self.lastSnapshot = PiPTimerSnapshot(
            timeText: "25:00",
            phaseTitle: "HỌC 25-5",
            cycleText: "Clock v2 · Sẵn sàng",
            progress: 0.0,
            isStudy: true,
            isRunning: false,
            studyTotalText: "0p"
        )
        super.init()
        loadCustomApps()
        setupDisplayLayer()
        setupPiPController()
    }

    func bind(to engine: TimerEngine) {
        self.timerEngine = engine
        updateSnapshotFromEngine()
        engine.onTickUpdate = { [weak self] in
            self?.updateSnapshotFromEngine()
        }
    }

    // MARK: - Setup

    private func setupDisplayLayer() {
        displayLayer.videoGravity = .resizeAspect
        displayLayer.backgroundColor = UIColor.clear.cgColor

        var timebase: CMTimebase?
        CMTimebaseCreateWithSourceClock(
            allocator: kCFAllocatorDefault,
            sourceClock: CMClockGetHostTimeClock(),
            timebaseOut: &timebase
        )
        if let tb = timebase {
            CMTimebaseSetTime(tb, time: .zero)
            CMTimebaseSetRate(tb, rate: 1.0)
            displayLayer.controlTimebase = tb
        }
    }

    private func setupPiPController() {
        guard AVPictureInPictureController.isPictureInPictureSupported() else {
            isPiPSupported = false
            return
        }

        let source = AVPictureInPictureController.ContentSource(
            sampleBufferDisplayLayer: displayLayer,
            playbackDelegate: self
        )
        let controller = AVPictureInPictureController(contentSource: source)
        controller.delegate = self
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        self.pipController = controller

        possibleObservation = controller.observe(\.isPictureInPicturePossible, options: [.initial, .new]) { [weak self] ctrl, _ in
            let possible = ctrl.isPictureInPicturePossible
            Task { @MainActor in
                self?.isPiPPossible = possible
            }
        }
        activeObservation = controller.observe(\.isPictureInPictureActive, options: [.initial, .new]) { [weak self] ctrl, _ in
            let active = ctrl.isPictureInPictureActive
            Task { @MainActor in
                self?.isPiPActive = active
            }
        }

        startHeartbeatRendering()
    }

    private func startHeartbeatRendering() {
        refreshTimer?.invalidate()
        renderCurrentFrame()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.renderCurrentFrame()
            }
        }
        if let refreshTimer {
            RunLoop.main.add(refreshTimer, forMode: .common)
        }
    }

    // MARK: - Public Controls

    func updateSnapshotFromEngine() {
        guard let engine = timerEngine else { return }
        lastSnapshot = PiPTimerSnapshot(
            timeText: TimeFormatters.mmss(engine.remainingSeconds),
            phaseTitle: engine.currentPhase == .study ? "TẬP TRUNG HỌC" : "NGHỈ NGƠI",
            cycleText: engine.cycleDisplayText,
            progress: engine.progress,
            isStudy: engine.currentPhase == .study,
            isRunning: engine.isRunning,
            studyTotalText: TimeFormatters.vietnameseDuration(engine.statsStore.todayRecord.studySeconds)
        )
        renderCurrentFrame()
        pipController?.invalidatePlaybackState()
    }

    func togglePiP() {
        if isPiPActive {
            stopPiP()
        } else {
            startPiP()
        }
    }

    func startPiP() {
        guard isPiPSupported else {
            statusNote = "Thiết bị này không hỗ trợ Picture-in-Picture."
            return
        }
        timerEngine?.audioManager.configureAudioSessionForPlayback()
        updateSnapshotFromEngine()
        renderCurrentFrame()

        guard let pipController else { return }
        if pipController.isPictureInPicturePossible {
            pipController.startPictureInPicture()
            statusNote = nil
        } else {
            // Retry shortly after layer has flushed a fresh frame
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                guard let self, let ctrl = self.pipController else { return }
                self.renderCurrentFrame()
                if ctrl.isPictureInPicturePossible {
                    ctrl.startPictureInPicture()
                    self.statusNote = nil
                } else {
                    self.statusNote = "Hãy bật Hình trong Hình trong Cài đặt iPhone → Cài đặt chung → Hình trong Hình."
                }
            }
        }
    }

    func stopPiP() {
        pipController?.stopPictureInPicture()
    }

    /// Starts floating PiP timer window and immediately launches the selected target app.
    func launchAppWithFloatingPiP(_ app: QuickAppItem) {
        if !isPiPActive {
            startPiP()
        }
        let delay: TimeInterval = isPiPActive ? 0.05 : 0.45
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.openExternalApp(app)
        }
    }

    func openExternalApp(_ app: QuickAppItem) {
        let openFallback = {
            if let webURL = URL(string: app.fallbackWebURL) {
                UIApplication.shared.open(webURL, options: [:], completionHandler: nil)
            }
        }

        if let schemeURL = URL(string: app.urlScheme), UIApplication.shared.canOpenURL(schemeURL) {
            UIApplication.shared.open(schemeURL, options: [:]) { success in
                if !success {
                    openFallback()
                }
            }
        } else {
            openFallback()
        }
    }

    // MARK: - Custom Apps CRUD

    func addCustomApp(name: String, urlOrScheme: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var trimmedURL = urlOrScheme.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !trimmedURL.isEmpty else { return }

        if !trimmedURL.contains("://") {
            trimmedURL = "https://\(trimmedURL)"
        }

        let item = QuickAppItem(
            id: "custom_app_\(UUID().uuidString.prefix(6))",
            name: trimmedName,
            iconSystemName: "app.dashed",
            urlScheme: trimmedURL,
            fallbackWebURL: trimmedURL,
            accentHex: "22D3EE",
            isCustom: true
        )
        customApps.insert(item, at: 0)
        saveCustomApps()
    }

    func removeCustomApp(_ item: QuickAppItem) {
        customApps.removeAll { $0.id == item.id }
        saveCustomApps()
    }

    private func saveCustomApps() {
        if let data = try? JSONEncoder().encode(customApps) {
            UserDefaults.standard.set(data, forKey: customAppsKey)
        }
    }

    private func loadCustomApps() {
        guard let data = UserDefaults.standard.data(forKey: customAppsKey),
              let items = try? JSONDecoder().decode([QuickAppItem].self, from: data) else {
            return
        }
        customApps = items
    }

    // MARK: - Frame Rendering to CMSampleBuffer

    private func renderCurrentFrame() {
        if displayLayer.sampleBufferRenderer.status == .failed {
            displayLayer.sampleBufferRenderer.flush()
        }
        guard let buffer = makeSampleBuffer(from: lastSnapshot) else { return }
        displayLayer.sampleBufferRenderer.enqueue(buffer)
    }

    private func makeSampleBuffer(from snap: PiPTimerSnapshot) -> CMSampleBuffer? {
        let width = 480
        let height = 240

        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [String: Any]()
        ]

        var pixelBufferOut: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            width,
            height,
            kCVPixelFormatType_32BGRA,
            attrs as CFDictionary,
            &pixelBufferOut
        )
        guard status == kCVReturnSuccess, let pixelBuffer = pixelBufferOut else { return nil }

        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else { return nil }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        guard let ctx = CGContext(
            data: baseAddress,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        ) else { return nil }

        // Flip to UIKit top-left coordinates for crisp text rendering
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)

        UIGraphicsPushContext(ctx)
        drawPiPCard(in: CGRect(x: 0, y: 0, width: width, height: height), snap: snap, ctx: ctx)
        UIGraphicsPopContext()

        var formatDesc: CMVideoFormatDescription?
        let fmtStatus = CMVideoFormatDescriptionCreateForImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescriptionOut: &formatDesc
        )
        guard fmtStatus == noErr, let formatDescription = formatDesc else { return nil }

        let nowTime: CMTime = {
            if let tb = displayLayer.controlTimebase {
                let t = CMTimebaseGetTime(tb)
                if t.isValid { return t }
            }
            return CMClockGetTime(CMClockGetHostTimeClock())
        }()
        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: 1),
            presentationTimeStamp: nowTime,
            decodeTimeStamp: .invalid
        )

        var sampleBufferOut: CMSampleBuffer?
        let sbStatus = CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescription: formatDescription,
            sampleTiming: &timing,
            sampleBufferOut: &sampleBufferOut
        )
        guard sbStatus == noErr else { return nil }
        return sampleBufferOut
    }

    private func drawPiPCard(in rect: CGRect, snap: PiPTimerSnapshot, ctx: CGContext) {
        let accentUI = snap.isStudy
            ? UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1.0)
            : UIColor(red: 0.20, green: 0.87, blue: 0.62, alpha: 1.0)
        let secondaryUI = snap.isStudy
            ? UIColor(red: 0.20, green: 0.48, blue: 0.96, alpha: 1.0)
            : UIColor(red: 0.08, green: 0.68, blue: 0.62, alpha: 1.0)

        // Deep Obsidian Liquid Glass backdrop
        let bgColors = [
            UIColor(red: 0.04, green: 0.06, blue: 0.11, alpha: 1.0).cgColor,
            UIColor(red: 0.07, green: 0.11, blue: 0.18, alpha: 1.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 1]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: rect.width, y: rect.height),
                options: []
            )
        }

        // Ambient glow behind progress ring
        let glowColors = [
            accentUI.withAlphaComponent(0.32).cgColor,
            UIColor.clear.cgColor
        ] as CFArray
        if let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0, 1]) {
            ctx.drawRadialGradient(
                glow,
                startCenter: CGPoint(x: 96, y: 120),
                startRadius: 12,
                endCenter: CGPoint(x: 96, y: 120),
                endRadius: 115,
                options: []
            )
        }

        // Inner glass frame
        let frameRect = rect.insetBy(dx: 10, dy: 10)
        let framePath = UIBezierPath(roundedRect: frameRect, cornerRadius: 26)
        UIColor.white.withAlphaComponent(0.06).setFill()
        framePath.fill()
        accentUI.withAlphaComponent(0.45).setStroke()
        framePath.lineWidth = 2.0
        framePath.stroke()

        // Progress Ring on left
        let center = CGPoint(x: 98, y: 120)
        let radius: CGFloat = 58
        let trackPath = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: 0,
            endAngle: .pi * 2,
            clockwise: true
        )
        UIColor.white.withAlphaComponent(0.14).setStroke()
        trackPath.lineWidth = 10
        trackPath.stroke()

        let startAngle = -CGFloat.pi / 2
        let endAngle = startAngle + CGFloat.pi * 2 * CGFloat(max(0.02, snap.progress))
        let progPath = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: true
        )
        accentUI.setStroke()
        progPath.lineWidth = 10
        progPath.lineCapStyle = .round
        progPath.stroke()

        // Percentage inside ring
        let pctStr = "\(Int((snap.progress * 100).rounded()))%"
        let pctAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .bold),
            .foregroundColor: UIColor.white
        ]
        let pctSize = pctStr.size(withAttributes: pctAttrs)
        pctStr.draw(
            at: CGPoint(x: center.x - pctSize.width / 2, y: center.y - pctSize.height / 2),
            withAttributes: pctAttrs
        )

        // Phase Pill
        let pillRect = CGRect(x: 186, y: 34, width: 174, height: 30)
        let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: 15)
        secondaryUI.withAlphaComponent(0.35).setFill()
        pillPath.fill()
        accentUI.withAlphaComponent(0.75).setStroke()
        pillPath.lineWidth = 1.2
        pillPath.stroke()

        let phaseAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .heavy),
            .foregroundColor: accentUI
        ]
        let phaseText = (snap.isRunning ? "● " : "❚❚ ") + snap.phaseTitle
        let pSize = phaseText.size(withAttributes: phaseAttrs)
        phaseText.draw(
            at: CGPoint(x: pillRect.midX - pSize.width / 2, y: pillRect.midY - pSize.height / 2),
            withAttributes: phaseAttrs
        )

        // Main Countdown Time
        let timeAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 64, weight: .bold),
            .foregroundColor: UIColor.white
        ]
        snap.timeText.draw(at: CGPoint(x: 184, y: 76), withAttributes: timeAttrs)

        // Subtitle: Cycle + Today Study
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 15, weight: .medium),
            .foregroundColor: UIColor.white.withAlphaComponent(0.76)
        ]
        let footerText = "Clock v2 · Hôm nay: \(snap.studyTotalText)"
        footerText.draw(at: CGPoint(x: 188, y: 164), withAttributes: subAttrs)

        let cycleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: accentUI.withAlphaComponent(0.85)
        ]
        snap.cycleText.draw(at: CGPoint(x: 188, y: 190), withAttributes: cycleAttrs)
    }
}

// MARK: - AVPictureInPictureControllerDelegate

extension PiPTimerManager: AVPictureInPictureControllerDelegate {
    nonisolated func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor in
            self.isPiPActive = true
        }
    }

    nonisolated func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        Task { @MainActor in
            self.isPiPActive = false
        }
    }

    nonisolated func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        failedToStartPictureInPictureWithError error: Error
    ) {
        Task { @MainActor in
            self.isPiPActive = false
            self.statusNote = "Không thể bật PiP: \(error.localizedDescription)"
        }
    }
}

// MARK: - AVPictureInPictureSampleBufferPlaybackDelegate

extension PiPTimerManager: AVPictureInPictureSampleBufferPlaybackDelegate {
    nonisolated func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        setPlaying playing: Bool
    ) {
        Task { @MainActor in
            guard let engine = self.timerEngine else { return }
            if playing && !engine.isRunning {
                engine.start()
            } else if !playing && engine.isRunning {
                engine.pause()
            }
        }
    }

    nonisolated func pictureInPictureControllerTimeRangeForPlayback(
        _ pictureInPictureController: AVPictureInPictureController
    ) -> CMTimeRange {
        CMTimeRange(start: .negativeInfinity, duration: .positiveInfinity)
    }

    nonisolated func pictureInPictureControllerIsPlaybackPaused(
        _ pictureInPictureController: AVPictureInPictureController
    ) -> Bool {
        // Return false so live timer updates smoothly while PiP is open
        return false
    }

    nonisolated func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        didTransitionToRenderSize newRenderSize: CMVideoDimensions
    ) {
        Task { @MainActor in
            self.renderCurrentFrame()
        }
    }

    nonisolated func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        skipByInterval skipInterval: CMTime,
        completion completionHandler: @escaping () -> Void
    ) {
        if skipInterval.seconds > 0 {
            Task { @MainActor in
                self.timerEngine?.skipPhase()
            }
        }
        completionHandler()
    }
}

// MARK: - Hidden / Inline Display Layer Host View

struct PiPLayerHostView: UIViewRepresentable {
    let displayLayer: AVSampleBufferDisplayLayer

    final class ContainerView: UIView {
        var sampleLayer: AVSampleBufferDisplayLayer?

        override func layoutSubviews() {
            super.layoutSubviews()
            sampleLayer?.frame = bounds
        }
    }

    func makeUIView(context: Context) -> ContainerView {
        let view = ContainerView()
        view.backgroundColor = .clear
        displayLayer.frame = view.bounds
        view.layer.addSublayer(displayLayer)
        view.sampleLayer = displayLayer
        return view
    }

    func updateUIView(_ uiView: ContainerView, context: Context) {
        if displayLayer.superlayer !== uiView.layer {
            displayLayer.removeFromSuperlayer()
            uiView.layer.addSublayer(displayLayer)
            uiView.sampleLayer = displayLayer
        }
        displayLayer.frame = uiView.bounds
    }
}
