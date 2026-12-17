import AppKit
import Sparkle
import SwiftUI

final class SoftwareUpdates: NSObject, SPUUpdaterDelegate, SPUStandardUserDriverDelegate {
    static let useGitHubKey = "SirinUpdatesUseGitHub"
    static let includeBetaKey = "SirinUpdatesIncludeBeta"
    private(set) var controller: SPUStandardUpdaterController?
    private(set) var pendingVersion: String?

    func start() {
        guard Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil else { return }
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: self)
    }

    func feedURLString(for updater: SPUUpdater) -> String? {
        let info = Bundle.main.infoDictionary ?? [:]
        let github = UserDefaults.standard.bool(forKey: Self.useGitHubKey) && info["SirinGitHubFeedURL"] != nil
        if UserDefaults.standard.bool(forKey: Self.includeBetaKey) {
            return info[github ? "SirinGitHubBetaFeedURL" : "SirinBetaFeedURL"] as? String
        }
        return github ? info["SirinGitHubFeedURL"] as? String : nil
    }

    func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        UserDefaults.standard.bool(forKey: Self.includeBetaKey) ? ["beta"] : []
    }

    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        if !state.userInitiated { pendingVersion = update.displayVersionString }
    }

    func standardUserDriverWillFinishUpdateSession() { pendingVersion = nil }
}

struct UpdateSettings: View {
    let controller: SPUStandardUpdaterController
    @AppStorage(SoftwareUpdates.useGitHubKey) private var useGitHub = false
    @AppStorage(SoftwareUpdates.includeBetaKey) private var includeBeta = false
    @State private var checks = false
    @State private var downloads = false
    @State private var canCheck = false

    var body: some View {
        let updater = controller.updater
        VStack(spacing: 8) {
            Button("检查更新…") { controller.checkForUpdates(nil) }.disabled(!canCheck)
            if Bundle.main.object(forInfoDictionaryKey: "SirinGitHubFeedURL") != nil {
                Picker("更新来源", selection: $useGitHub) {
                    Text("七牛 CDN").tag(false)
                    Text("GitHub Releases").tag(true)
                }
                .disabled(!canCheck)
            }
            Toggle("自动检查更新", isOn: Binding(get: { checks }, set: { updater.automaticallyChecksForUpdates = $0 }))
            Toggle("接收 Beta 测试版", isOn: $includeBeta)
                .disabled(!canCheck)
            Toggle("自动下载并在退出时安装", isOn: Binding(get: { downloads }, set: { updater.automaticallyDownloadsUpdates = $0 }))
                .disabled(!checks)
        }
        .fixedSize()
        .onChange(of: includeBeta) { _ in updater.resetUpdateCycleAfterShortDelay() }
        .onChange(of: useGitHub) { _ in updater.resetUpdateCycleAfterShortDelay() }
        .onReceive(updater.publisher(for: \.automaticallyChecksForUpdates)) { checks = $0 }
        .onReceive(updater.publisher(for: \.automaticallyDownloadsUpdates)) { downloads = $0 }
        .onReceive(updater.publisher(for: \.canCheckForUpdates)) { canCheck = $0 }
    }
}

// Local builds have no signed Sparkle feed. Only look up the stable release
// on explicit request, without enabling automatic updates or installing it.
struct LocalUpdateCheck: View {
    static let releases = URL(string: "https://github.com/MiSAKASiRiN/sirinisland/releases")!
    @State private var checking = false
    @State private var result: String?

    var body: some View {
        Button("检查更新…") { checking = true }
            .disabled(checking)
            .overlay(alignment: .trailing) {
                if checking { ProgressView().controlSize(.small).offset(x: 24) }
            }
            .task(id: checking) {
                guard checking else { return }
                let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                let message = await Self.check(current: current)
                guard !Task.isCancelled else { return }
                result = message
                checking = false
            }
            .alert("检查更新", isPresented: Binding(get: { result != nil }, set: { if !$0 { result = nil } })) {
                Button("查看发布页") { NSWorkspace.shared.open(Self.releases) }
                Button("好", role: .cancel) {}
            } message: {
                Text(result ?? "")
            }
    }

    static func check(current: String?, session: URLSession = .shared) async -> String {
        let request = URLRequest(url: releases.appendingPathComponent("latest"),
                                 cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        do {
            // GitHub redirects /latest to the stable tag, or to the release
            // list if no stable release is available.
            let (_, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let url = http.url, url.scheme == "https", url.host == releases.host,
                  let current else { throw URLError(.badServerResponse) }
            if url.path.lowercased() == releases.path.lowercased() {
                return "GitHub 发布页暂未提供最新稳定版。"
            }
            let tag = url.lastPathComponent
            guard url.deletingLastPathComponent().path.lowercased() == releases.path.lowercased() + "/tag",
                  tag.range(of: #"^v[0-9]+(\.[0-9]+){1,2}$"#, options: .regularExpression) != nil
            else { throw URLError(.cannotParseResponse) }
            let latest = String(tag.dropFirst())
            if latest.compare(current, options: .numeric) == .orderedDescending {
                return "发现新版本 \(latest)，当前版本为 \(current)。可前往 GitHub 发布页下载。"
            }
            return "未发现更新。当前版本为 \(current)，最新稳定版为 \(latest)。"
        } catch {
            return "无法检查更新。请稍后重试，或前往 GitHub 发布页查看。"
        }
    }
}
