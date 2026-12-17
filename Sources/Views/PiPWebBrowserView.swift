import SwiftUI
import WebKit

struct PiPWebBrowserSheet: View {
    let appName: String
    let initialURLString: String
    @Environment(\.dismiss) private var dismiss
    @State private var currentURLText: String = ""
    @State private var urlToLoad: URL? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.04, green: 0.06, blue: 0.10).ignoresSafeArea()

                VStack(spacing: 10) {
                    // Address bar
                    HStack(spacing: 10) {
                        Image(systemName: "globe")
                            .foregroundStyle(.cyan)
                        TextField("Nhập địa chỉ web hoặc video...", text: $currentURLText)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.URL)
                            .foregroundStyle(.white)
                            .submitLabel(.go)
                            .onSubmit {
                                loadInputURL()
                            }
                        Button {
                            loadInputURL()
                        } label: {
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.cyan)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.cyan.opacity(0.35), lineWidth: 1)
                    )
                    .padding(.horizontal, 14)

                    // Helper tip for Web Video PiP
                    HStack(spacing: 8) {
                        Image(systemName: "pip.enter")
                            .foregroundStyle(.cyan)
                        Text("Phát video ở chế độ toàn màn hình rồi bấm biểu tượng PiP (hoặc vuốt về Home) để thu nhỏ thành cửa sổ nổi.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    if let url = urlToLoad {
                        PiPCapableWebView(url: url)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
                            )
                            .padding(.horizontal, 12)
                            .padding(.bottom, 10)
                    } else {
                        Spacer()
                        ProgressView()
                            .tint(.cyan)
                        Spacer()
                    }
                }
            }
            .navigationTitle("PiP Web · \(appName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                    .foregroundStyle(.cyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            currentURLText = initialURLString
            loadInputURL()
        }
    }

    private func loadInputURL() {
        var str = currentURLText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !str.contains("://") {
            str = "https://\(str)"
        }
        urlToLoad = URL(string: str)
    }
}

struct PiPCapableWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.05, green: 0.07, blue: 0.12, alpha: 1.0)
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url != url {
            uiView.load(URLRequest(url: url))
        }
    }
}
