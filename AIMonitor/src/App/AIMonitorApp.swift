import SwiftUI

@main
struct AIMonitorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: NSPanel!
    private let appState = AppState()
    private var menuDelegate: StatusItemMenuDelegate!
    private var outsideClickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.title = "AI"
            button.font = NSFont.systemFont(ofSize: 12, weight: .bold)
        }

        let hostingView = NSHostingController(
            rootView: MenuBarContentView().environment(appState)
        )

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: AppConfig.popoverWidth, height: AppConfig.popoverIdealHeight),
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.transient, .ignoresCycle]
        panel.contentViewController = hostingView
        panel.minSize = NSSize(
            width: AppConfig.popoverWidth - AppConfig.sidebarWidth,
            height: AppConfig.popoverMinHeight
        )
        panel.isReleasedWhenClosed = false

        menuDelegate = StatusItemMenuDelegate { [weak self] in
            self?.togglePanel()
        }

        let menu = NSMenu()
        menu.delegate = menuDelegate
        statusItem.menu = menu
    }

    private func togglePanel() {
        if panel.isVisible {
            closePanel()
        } else {
            openPanel()
        }
    }

    private func openPanel() {
        guard let button = statusItem.button,
              let buttonWindow = button.window else { return }

        let buttonRect = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let panelWidth = panel.frame.width
        let x = buttonRect.midX - panelWidth / 2
        let y = buttonRect.minY - panel.frame.height

        panel.setFrameOrigin(NSPoint(x: x, y: y))
        panel.makeKeyAndOrderFront(nil)

        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            self?.closePanel()
        }
    }

    private func closePanel() {
        panel.orderOut(nil)
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}

final class StatusItemMenuDelegate: NSObject, NSMenuDelegate {
    private let onLeftClick: () -> Void

    init(onLeftClick: @escaping () -> Void) {
        self.onLeftClick = onLeftClick
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if NSApp.currentEvent?.type == .leftMouseDown {
            menu.cancelTracking()
            DispatchQueue.main.async {
                self.onLeftClick()
            }
        } else {
            menu.addItem(
                withTitle: "Quit AI Monitor",
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: "q"
            )
        }
    }
}
