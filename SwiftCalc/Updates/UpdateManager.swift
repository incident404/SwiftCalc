import Foundation
import AppKit

// MARK: - GitHub Release Models

struct GitHubRelease: Decodable {
    let tagName: String
    let htmlUrl: String
    let body: String?
    let assets: [GitHubAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlUrl = "html_url"
        case body
        case assets
    }

    /// Normalized version string without leading "v".
    var version: String {
        tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
    }

    /// Prefer a `.dmg` asset for macOS updates.
    var dmgAsset: GitHubAsset? {
        assets.first { $0.name.lowercased().hasSuffix(".dmg") }
    }
}

struct GitHubAsset: Decodable {
    let name: String
    let browserDownloadUrl: String

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadUrl = "browser_download_url"
    }
}

// MARK: - UpdateState

enum UpdateStatus: Equatable {
    case idle
    case checking
    case upToDate(version: String)
    case updateAvailable(version: String)
    case downloading
    case installing
    case error(String)
}

// MARK: - UpdateManager

/// Lightweight built-in updater using GitHub Releases API (zero third-party dependencies).
@MainActor
final class UpdateManager: ObservableObject {

    static let shared = UpdateManager()

    static let repoURL = URL(string: "https://github.com/incident404/SwiftCalc")!
    private static let latestReleaseAPI = URL(string: "https://api.github.com/repos/incident404/SwiftCalc/releases/latest")!
    private static let latestReleaseWeb = URL(string: "https://github.com/incident404/SwiftCalc/releases/latest")!

    @Published var status: UpdateStatus = .idle

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1"
    }

    private init() {}

    // MARK: - Version Comparison

    /// Returns `true` if `candidate` is strictly newer than `current` (e.g. "1.2" > "1.1").
    nonisolated static func isNewerVersion(_ candidate: String, than current: String) -> Bool {
        let cleanCandidate = candidate.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
        let cleanCurrent = current.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))

        let partsA = cleanCandidate.split(separator: ".").map { Int($0) ?? 0 }
        let partsB = cleanCurrent.split(separator: ".").map { Int($0) ?? 0 }

        let count = max(partsA.count, partsB.count)
        for i in 0..<count {
            let a = i < partsA.count ? partsA[i] : 0
            let b = i < partsB.count ? partsB[i] : 0
            if a != b {
                return a > b
            }
        }
        return false
    }

    // MARK: - Check for Updates

    /// Check GitHub Releases for a newer version.
    /// - Parameter silent: When `true` (on app launch), only notifies the user if an update is found.
    func checkForUpdates(silent: Bool = false) {
        if case .checking = status { return }
        if case .downloading = status { return }
        if case .installing = status { return }

        status = .checking

        Task {
            do {
                guard let release = try await fetchLatestRelease() else {
                    status = .upToDate(version: currentVersion)
                    if !silent {
                        showUpToDateAlert()
                    }
                    return
                }

                if Self.isNewerVersion(release.version, than: currentVersion) {
                    status = .updateAvailable(version: release.version)
                    promptUpdateAvailable(release)
                } else {
                    status = .upToDate(version: currentVersion)
                    if !silent {
                        showUpToDateAlert()
                    }
                }
            } catch {
                status = silent ? .idle : .error("Could not check for updates.")
                if !silent {
                    showErrorAlert(error.localizedDescription)
                }
            }
        }
    }

    private func fetchLatestRelease() async throws -> GitHubRelease? {
        var request = URLRequest(url: Self.latestReleaseAPI)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("SwiftCalc/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 10

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw UpdateError.networkError
        }

        if httpResponse.statusCode == 404 {
            return nil
        }

        if httpResponse.statusCode == 200 {
            return try JSONDecoder().decode(GitHubRelease.self, from: data)
        }

        // Fall back to web redirect if GitHub API rate-limits (403 / 429)
        if httpResponse.statusCode == 403 || httpResponse.statusCode == 429 {
            return try await fetchLatestReleaseFromWeb()
        }

        throw UpdateError.serverError(httpResponse.statusCode)
    }

    private func fetchLatestReleaseFromWeb() async throws -> GitHubRelease? {
        var request = URLRequest(url: Self.latestReleaseWeb)
        request.httpMethod = "HEAD"
        request.setValue("SwiftCalc/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 10

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...399).contains(httpResponse.statusCode),
              let finalURL = httpResponse.url else {
            throw UpdateError.networkError
        }

        // Redirected to .../releases/tag/<tag> when a release exists
        let components = finalURL.pathComponents
        guard let tagIndex = components.firstIndex(of: "tag"),
              tagIndex + 1 < components.count else {
            return nil
        }

        let tag = components[tagIndex + 1]
        let version = tag.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
        let dmgName = "SwiftCalc-\(version)-arm64.dmg"
        let dmgURL = "https://github.com/incident404/SwiftCalc/releases/download/\(tag)/\(dmgName)"

        return GitHubRelease(
            tagName: tag,
            htmlUrl: finalURL.absoluteString,
            body: nil,
            assets: [GitHubAsset(name: dmgName, browserDownloadUrl: dmgURL)]
        )
    }

    // MARK: - Alerts

    private func promptUpdateAvailable(_ release: GitHubRelease) {
        let alert = NSAlert()
        alert.messageText = "SwiftCalc \(release.version) is available"
        var info = "You are currently running version \(currentVersion)."
        if let body = release.body?.trimmingCharacters(in: .whitespacesAndNewlines), !body.isEmpty {
            let preview = body.count > 240 ? String(body.prefix(240)) + "..." : body
            info += "\n\n\(preview)"
        }
        alert.informativeText = info
        alert.alertStyle = .informational

        if release.dmgAsset != nil {
            alert.addButton(withTitle: "Download & Install")
        }
        alert.addButton(withTitle: "Open GitHub")
        alert.addButton(withTitle: "Later")

        let response = alert.runModal()
        if release.dmgAsset != nil {
            if response == .alertFirstButtonReturn {
                downloadAndInstall(release)
            } else if response == .alertSecondButtonReturn, let url = URL(string: release.htmlUrl) {
                NSWorkspace.shared.open(url)
            }
        } else if response == .alertFirstButtonReturn, let url = URL(string: release.htmlUrl) {
            NSWorkspace.shared.open(url)
        }
    }

    private func showUpToDateAlert() {
        let alert = NSAlert()
        alert.messageText = "You're up to date!"
        alert.informativeText = "SwiftCalc \(currentVersion) is the latest version."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private func showErrorAlert(_ detail: String) {
        let alert = NSAlert()
        alert.messageText = "Update Check Failed"
        alert.informativeText = detail
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    // MARK: - Download & Install

    private func downloadAndInstall(_ release: GitHubRelease) {
        guard let asset = release.dmgAsset,
              let assetURL = URL(string: asset.browserDownloadUrl) else {
            if let url = URL(string: release.htmlUrl) {
                NSWorkspace.shared.open(url)
            }
            return
        }

        status = .downloading

        Task {
            do {
                let (tempDownloadURL, response) = try await URLSession.shared.download(from: assetURL)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    throw UpdateError.downloadFailed
                }

                let tempDir = FileManager.default.temporaryDirectory
                    .appendingPathComponent("SwiftCalcUpdate-\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

                let dmgURL = tempDir.appendingPathComponent(asset.name)
                try FileManager.default.moveItem(at: tempDownloadURL, to: dmgURL)

                status = .installing
                try await installFromDMG(at: dmgURL, tempDir: tempDir)
            } catch {
                status = .error("Update failed.")
                showErrorAlert("Could not install the update: \(error.localizedDescription)")
            }
        }
    }

    private func installFromDMG(at dmgURL: URL, tempDir: URL) async throws {
        let mountPoint = tempDir.appendingPathComponent("mount", isDirectory: true)
        try FileManager.default.createDirectory(at: mountPoint, withIntermediateDirectories: true)

        let currentAppURL = Bundle.main.bundleURL
        let isRunningAppBundle = currentAppURL.pathExtension == "app"
        let isWritable = FileManager.default.isWritableFile(atPath: currentAppURL.deletingLastPathComponent().path)

        // If not running from a writable .app bundle, open the DMG for manual drag-and-drop
        guard isRunningAppBundle && isWritable else {
            NSWorkspace.shared.open(dmgURL)
            status = .idle
            return
        }

        // Mount DMG, copy app to staging, detach DMG
        let attachStatus = try await runProcess("/usr/bin/hdiutil", arguments: [
            "attach", dmgURL.path, "-nobrowse", "-quiet", "-mountpoint", mountPoint.path
        ])
        guard attachStatus == 0 else {
            throw UpdateError.mountFailed
        }

        let mountedAppURL = mountPoint.appendingPathComponent("SwiftCalc.app")
        let stagedAppURL = tempDir.appendingPathComponent("SwiftCalc.app")

        do {
            try FileManager.default.copyItem(at: mountedAppURL, to: stagedAppURL)
        } catch {
            _ = try? await runProcess("/usr/bin/hdiutil", arguments: ["detach", mountPoint.path, "-quiet"])
            throw error
        }

        _ = try? await runProcess("/usr/bin/hdiutil", arguments: ["detach", mountPoint.path, "-quiet"])
        try? FileManager.default.removeItem(at: dmgURL)
        _ = try? await runProcess("/usr/bin/xattr", arguments: ["-cr", stagedAppURL.path])

        // Launch detached shell script to swap the .app after this process exits, then relaunch
        let pid = ProcessInfo.processInfo.processIdentifier
        let targetPath = currentAppURL.path
        let stagedPath = stagedAppURL.path
        let tempDirPath = tempDir.path

        let script = """
        while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
        rm -rf "\(targetPath)"
        mv "\(stagedPath)" "\(targetPath)"
        rm -rf "\(tempDirPath)"
        open "\(targetPath)"
        """

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-c", script]
        try proc.run()

        NSApp.terminate(nil)
    }

    private func runProcess(_ path: String, arguments: [String]) async throws -> Int32 {
        try await withCheckedThrowingContinuation { continuation in
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: path)
            proc.arguments = arguments
            proc.terminationHandler = { process in
                continuation.resume(returning: process.terminationStatus)
            }
            do {
                try proc.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

enum UpdateError: LocalizedError {
    case networkError
    case serverError(Int)
    case downloadFailed
    case mountFailed

    var errorDescription: String? {
        switch self {
        case .networkError:         return "Network connection error."
        case .serverError(let code):return "GitHub returned HTTP \(code)."
        case .downloadFailed:       return "Failed to download the update file."
        case .mountFailed:          return "Failed to mount the update disk image."
        }
    }
}
