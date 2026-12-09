import AppKit
import SwiftUI

// MARK: - AboutView

struct AboutView: View {
    @ObservedObject var updateManager = UpdateManager.shared

    var body: some View {
        VStack(spacing: 14) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 72, height: 72)
            }

            VStack(spacing: 4) {
                Text("SwiftCalc")
                    .font(.system(size: 18, weight: .bold))

                Text("Version \(updateManager.currentVersion)")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            Link("github.com/incident404/SwiftCalc", destination: UpdateManager.repoURL)
                .font(.system(size: 12, weight: .medium))

            Divider()
                .padding(.horizontal, 12)

            VStack(spacing: 8) {
                Button(action: {
                    updateManager.checkForUpdates(silent: false)
                }) {
                    HStack(spacing: 6) {
                        if isBusy {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(buttonTitle)
                    }
                    .frame(minWidth: 150)
                }
                .controlSize(.regular)
                .disabled(isBusy)

                if let statusLabel = statusText {
                    Text(statusLabel)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .frame(width: 300)
    }

    private var isBusy: Bool {
        switch updateManager.status {
        case .checking, .downloading, .installing:
            return true
        default:
            return false
        }
    }

    private var buttonTitle: String {
        switch updateManager.status {
        case .checking:    return "Checking..."
        case .downloading: return "Downloading..."
        case .installing:  return "Installing..."
        default:           return "Check for Updates..."
        }
    }

    private var statusText: String? {
        switch updateManager.status {
        case .upToDate(let v):        return "SwiftCalc \(v) is up to date"
        case .updateAvailable(let v): return "Version \(v) is available"
        case .error(let msg):         return msg
        default:                      return nil
        }
    }
}

// MARK: - AboutWindowController

@MainActor
final class AboutWindowController: NSWindowController {

    static let shared = AboutWindowController()

    private init() {
        let hostingView = NSHostingView(rootView: AboutView())
        let fittingSize = hostingView.fittingSize

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: fittingSize),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "About SwiftCalc"
        window.contentView = hostingView
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showAbout() {
        window?.center()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
