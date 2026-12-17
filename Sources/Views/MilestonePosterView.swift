import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Transferable PNG for Share / Save to Files

struct ExportedPNGImage: Transferable, Sendable {
    let data: Data
    let fileName: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .png) { item in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(item.fileName)
            try item.data.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}

// MARK: - Photo Library Save Helper

private final class PhotoSaveHandler: NSObject {
    var onComplete: ((Error?) -> Void)?

    @objc func image(_ image: UIImage, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer?) {
        onComplete?(error)
    }
}

// MARK: - High-Resolution Exportable Milestone Poster Canvas (3 / 10 / 30 / 300 days)

struct MilestonePosterCanvas: View {
    let milestone: StreakMilestone
    let totalStudySeconds: Int
    let totalRestSeconds: Int
    let achievedDate: Date

    private var formattedDate: String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "dd 'tháng' MM, yyyy"
        return fmt.string(from: achievedDate)
    }

    var body: some View {
        ZStack {
            // Deep obsidian radial canvas
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.04, blue: 0.09),
                    Color(red: 0.06, green: 0.08, blue: 0.16),
                    Color(red: 0.02, green: 0.03, blue: 0.07)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Radiant tier ambient orbs (rendered explicitly for crisp ImageRenderer output)
            Circle()
                .fill(milestone.gradientColors[0].opacity(0.42))
                .frame(width: 260, height: 260)
                .blur(radius: 58)
                .offset(x: -95, y: -150)

            Circle()
                .fill((milestone.gradientColors.last ?? .blue).opacity(0.38))
                .frame(width: 250, height: 250)
                .blur(radius: 62)
                .offset(x: 110, y: 140)

            // Decorative orbital rings
            Circle()
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), milestone.accentColor.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
                .frame(width: 270, height: 270)
                .offset(y: -48)

            Circle()
                .stroke(milestone.accentColor.opacity(0.18), style: StrokeStyle(lineWidth: 1, dash: [4, 6]))
                .frame(width: 315, height: 315)
                .offset(y: -48)

            // Outer Liquid Glass Poster Frame
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.55), milestone.accentColor.opacity(0.45), Color.white.opacity(0.14)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
                .padding(14)

            // Poster Content
            VStack(spacing: 14) {
                // Top Brand Header
                HStack(spacing: 10) {
                    Image("BrandLogo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        Text("CLOCK v2")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(.white)
                        Text("CHỨNG NHẬN CHUỖI TẬP TRUNG")
                            .font(.system(size: 8.5, weight: .semibold))
                            .tracking(0.8)
                            .foregroundStyle(.white.opacity(0.65))
                    }

                    Spacer()

                    Text(milestone.badgeLabel)
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            LinearGradient(colors: milestone.gradientColors, startPoint: .leading, endPoint: .trailing),
                            in: Capsule()
                        )
                }

                Spacer(minLength: 4)

                // Center Emblem & Giant Streak Number
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [milestone.accentColor.opacity(0.32), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 92
                            )
                        )
                        .frame(width: 175, height: 175)

                    VStack(spacing: 4) {
                        Image(systemName: milestone.iconName)
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(colors: [.white, milestone.accentColor], startPoint: .top, endPoint: .bottom)
                            )

                        Text("\(milestone.rawValue)")
                            .font(.system(size: 74, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.white] + milestone.gradientColors,
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: milestone.accentColor.opacity(0.6), radius: 14, x: 0, y: 6)

                        Text("NGÀY STREAK LIÊN TIẾP")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(2.0)
                            .foregroundStyle(.white.opacity(0.92))
                    }
                }

                // Title + Quote
                VStack(spacing: 5) {
                    Text(milestone.title)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(.white)

                    Text("“\(milestone.quote)”")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }

                // 2 Liquid Glass Stats Tiles: Total Study & Total Rest
                HStack(spacing: 10) {
                    posterStatTile(
                        title: "TỔNG THỜI GIAN HỌC",
                        value: TimeFormatters.cardDuration(totalStudySeconds),
                        icon: "bolt.fill",
                        color: TimerPhase.study.primaryColor
                    )

                    posterStatTile(
                        title: "TỔNG THỜI GIAN NGHỈ",
                        value: TimeFormatters.cardDuration(totalRestSeconds),
                        icon: "leaf.fill",
                        color: TimerPhase.rest.primaryColor
                    )
                }

                // Footer Date Strip
                HStack {
                    Label(formattedDate, systemImage: "calendar")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.68))
                    Spacer()
                    Text("Clock v2 · 25-5 Mastery")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(milestone.accentColor)
                }
                .padding(.top, 4)
            }
            .padding(28)
        }
        .frame(width: 360, height: 450)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    private func posterStatTile(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(.white.opacity(0.68))
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.35), color.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

// MARK: - Interactive Modal Sheet to Preview, Save to Photos, or Share PNG

struct MilestonePosterSheet: View {
    let milestone: StreakMilestone
    let totalStudySeconds: Int
    let totalRestSeconds: Int
    let isUnlocked: Bool
    var onDismissComplete: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var renderedImage: UIImage? = nil
    @State private var exportedFile: ExportedPNGImage? = nil
    @State private var saveStatusMessage: String? = nil
    @State private var saveSucceeded: Bool = false
    @State private var photoSaveHandler = PhotoSaveHandler()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.03, green: 0.05, blue: 0.09).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        if !isUnlocked {
                            HStack(spacing: 8) {
                                Image(systemName: "eye.fill")
                                    .foregroundStyle(.cyan)
                                Text("Chế độ xem trước mẫu · Đạt \(milestone.rawValue) ngày để tự động bật chúc mừng!")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.82))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.cyan.opacity(0.14), in: Capsule())
                        }

                        // Poster Preview
                        MilestonePosterCanvas(
                            milestone: milestone,
                            totalStudySeconds: totalStudySeconds,
                            totalRestSeconds: totalRestSeconds,
                            achievedDate: Date()
                        )
                        .shadow(color: milestone.accentColor.opacity(0.35), radius: 24, x: 0, y: 12)

                        // Save to Photos Button
                        LiquidGlassActionButton(
                            title: saveSucceeded ? "Đã Lưu Vào Thư Viện Ảnh!" : "Tải Ảnh Về Máy (Thư Viện Ảnh)",
                            icon: saveSucceeded ? "checkmark.circle.fill" : "square.and.arrow.down.fill",
                            tint: saveSucceeded ? .green : milestone.accentColor,
                            isProminent: true
                        ) {
                            savePosterToPhotos()
                        }

                        // Share / Save to Files PNG Button
                        if let file = exportedFile {
                            ShareLink(
                                item: file,
                                preview: SharePreview(
                                    "Clock v2 · Chuỗi \(milestone.rawValue) ngày",
                                    image: Image("BrandLogo")
                                )
                            ) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text("Chia Sẻ Hoặc Lưu Tệp PNG")
                                        .font(.system(size: 15, weight: .semibold))
                                }
                                .foregroundStyle(.white)
                                .padding(.vertical, 13)
                                .frame(maxWidth: .infinity)
                                .background(Color.white.opacity(0.09), in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
                            }
                        }

                        if let msg = saveStatusMessage {
                            Text(msg)
                                .font(.caption)
                                .foregroundStyle(saveSucceeded ? .green : .orange)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Thành Tựu \(milestone.rawValue) Ngày")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") {
                        onDismissComplete?()
                        dismiss()
                    }
                    .foregroundStyle(.cyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            renderHighResPoster()
        }
    }

    @MainActor
    private func renderHighResPoster() {
        let canvas = MilestonePosterCanvas(
            milestone: milestone,
            totalStudySeconds: totalStudySeconds,
            totalRestSeconds: totalRestSeconds,
            achievedDate: Date()
        )
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3.0 // 1080 x 1350 px crystal clear PNG
        if let uiImage = renderer.uiImage {
            self.renderedImage = uiImage
            if let png = uiImage.pngData() {
                self.exportedFile = ExportedPNGImage(
                    data: png,
                    fileName: "ClockV2_Streak_\(milestone.rawValue)Ngay.png"
                )
            }
        }
    }

    private func savePosterToPhotos() {
        if renderedImage == nil {
            renderHighResPoster()
        }
        guard let image = renderedImage else {
            saveStatusMessage = "Không thể xuất ảnh lúc này."
            return
        }

        photoSaveHandler.onComplete = { error in
            DispatchQueue.main.async {
                if let error {
                    saveSucceeded = false
                    saveStatusMessage = "Cần cấp quyền Ảnh trong Cài đặt iPhone (\(error.localizedDescription))."
                } else {
                    saveSucceeded = true
                    saveStatusMessage = "Ảnh độ phân giải cao (1080×1350) đã được lưu vào Thư viện Ảnh!"
                    let gen = UINotificationFeedbackGenerator()
                    gen.notificationOccurred(.success)
                }
            }
        }
        UIImageWriteToSavedPhotosAlbum(
            image,
            photoSaveHandler,
            #selector(PhotoSaveHandler.image(_:didFinishSavingWithError:contextInfo:)),
            nil
        )
    }
}
