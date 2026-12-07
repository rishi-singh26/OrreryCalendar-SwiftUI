//
//  InAppNotificationOverlay+macOS.swift
//  Orrery
//
//  Created by Rishi Singh on 16/10/26.
//

#if os(macOS)
import SwiftUI
import AppKit

struct InAppNotificationOverlayModifier: ViewModifier {
    @State private var controller = OverlayWindowController()
    
    func body(content: Content) -> some View {
        content
            .environment(\.notificationWindowID, controller.windowID)
            .background(
                WindowFinder { window in
                    controller.scheduleAttach(to: window)
                }
            )
    }
}

/// Resolves the `NSWindow` hosting this view once AppKit places it in a window.
private struct WindowFinder: NSViewRepresentable {
    var onResolve: (NSWindow) -> Void
    
    func makeNSView(context: Context) -> FinderView {
        let view = FinderView()
        view.onResolve = onResolve
        return view
    }
    
    func updateNSView(_ nsView: FinderView, context: Context) {
        nsView.onResolve = onResolve
        if let window = nsView.window {
            onResolve(window)
        }
    }
    
    final class FinderView: NSView {
        var onResolve: ((NSWindow) -> Void)?
        
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                onResolve?(window)
            }
        }
    }
}

/// Internal rather than private so that attaching and closing can be tested.
@MainActor
final class OverlayWindowController {
    private weak var hostWindow: NSWindow?
    private var panel: OverlayPanel?
    private var observers: [NSObjectProtocol] = []
    private var layoutObservation: NSKeyValueObservation?
    /// Identifies this window's overlay in `InAppNotificationManager`, which routes each
    /// notification to a single window.
    let windowID = UUID()
    
    /// Bumped when the host goes away, to void attaches that are still pending.
    private var closeCount = 0
    
    /// Watches the most recently scheduled window for closing. Separate from the observers
    /// set up on attaching, because the window can close before that.
    private var closeObserver: NSObjectProtocol?
    private weak var closeObservedHost: NSWindow?
    
    /// Attaches on the next main-actor turn: callers are inside a view update or layout
    /// pass, where the manager changes made by attaching can't be published. Does nothing
    /// if the host closes in the meantime. The returned task lets tests await the attach.
    @discardableResult
    func scheduleAttach(to window: NSWindow) -> Task<Void, Never> {
        observeClose(of: window)
        let scheduledAt = closeCount
        return Task { @MainActor in
            guard scheduledAt == closeCount else { return }
            attach(to: window)
        }
    }
    
    private func observeClose(of window: NSWindow) {
        guard closeObservedHost !== window || closeObserver == nil else { return }
        stopObservingClose()
        closeObservedHost = window
        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.hostDidClose() }
        }
    }
    
    private func stopObservingClose() {
        if let closeObserver { NotificationCenter.default.removeObserver(closeObserver) }
        closeObserver = nil
        closeObservedHost = nil
    }
    
    private func hostDidClose() {
        closeCount += 1
        stopObservingClose()
        detach()
        // `detach` only unregisters an attached overlay. If this one never attached, a
        // toast may still be waiting for it.
        InAppNotificationManager.shared.unregisterWindow(windowID)
    }
    
    private func attach(to window: NSWindow) {
        // Already attached to this window (body re-evaluated): nothing to do.
        guard hostWindow !== window || panel == nil else { return }
        detach()
        hostWindow = window
        
        let manager = InAppNotificationManager.shared
        manager.registerWindow(windowID)
        if window.isKeyWindow {
            manager.markWindowActive(windowID)
        }
        
        let newPanel = OverlayPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = false
        newPanel.isReleasedWhenClosed = false
        // Click-through is decided per-pixel: OverlayPanel forwards events that miss the
        // notification content to the host window (see OverlayPanel.sendEvent).
        newPanel.ignoresMouseEvents = false
        newPanel.acceptsMouseMovedEvents = true
        newPanel.contentView = PassthroughHostingView(
            rootView: NotificationContainer(windowID: windowID)
                .environmentObject(InAppNotificationManager.shared)
        )
        panel = newPanel
        
        window.addChildWindow(newPanel, ordered: .above)
        syncFrame()
        
        // The toolbar can appear or change height without the window being resized.
        layoutObservation = window.observe(\.contentLayoutRect) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.syncFrame() }
        }
        
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: NSWindow.didResizeNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.syncFrame() }
            },
            center.addObserver(forName: NSWindow.didMoveNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.syncFrame() }
            },
            center.addObserver(forName: NSWindow.didChangeScreenNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.syncFrame() }
            },
            center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    InAppNotificationManager.shared.markWindowActive(self.windowID)
                }
            },
        ]
    }
    
    /// Child windows don't reliably track their parent's size, so re-derive the panel's
    /// frame from the host window's content layout area (excluding the title bar and
    /// toolbar) on every resize/move/screen change, and when that area itself changes.
    private func syncFrame() {
        guard let hostWindow, let panel else { return }
        // `contentLayoutRect` is the content area *below* the title bar and toolbar, so
        // notifications sit under them instead of covering them.
        panel.setFrame(hostWindow.convertToScreen(hostWindow.contentLayoutRect), display: true)
    }
    
    private func detach() {
        // The first attach detaches too; unregistering then would drop a toast that was
        // posted to this window before it registered.
        if panel != nil {
            InAppNotificationManager.shared.unregisterWindow(windowID)
        }
        if let hostWindow, let panel {
            hostWindow.removeChildWindow(panel)
        }
        panel?.close()
        panel = nil
        hostWindow = nil
        layoutObservation = nil
        let center = NotificationCenter.default
        observers.forEach { center.removeObserver($0) }
        observers.removeAll()
    }
}

/// Borderless overlay that never takes key/main status from the host window, and hands any
/// mouse/scroll event that doesn't land on notification content to its parent window.
/// Returning `nil` from `hitTest` alone isn't enough: a window still *receives* the event the
/// window server routed to it, so without forwarding the transparent overlay would swallow
/// every click meant for the host window.
private final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    
    /// True between a mouse-down that missed the content and the matching mouse-up, so the
    /// drag/up events of that gesture are also forwarded to the host.
    private var forwardingGesture = false
    
    private func hitsContent(_ event: NSEvent) -> Bool {
        guard let contentView, let container = contentView.superview else { return false }
        return contentView.hitTest(container.convert(event.locationInWindow, from: nil)) != nil
    }
    
    override func sendEvent(_ event: NSEvent) {
        guard let parent else {
            super.sendEvent(event)
            return
        }
        let forward: Bool
        switch event.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            forwardingGesture = !hitsContent(event)
            forward = forwardingGesture
        case .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
            forward = forwardingGesture
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            forward = forwardingGesture
            forwardingGesture = false
        case .mouseMoved, .scrollWheel:
            forward = !hitsContent(event)
        default:
            forward = false
        }
        guard forward, let forwarded = translated(event, to: parent) else {
            super.sendEvent(event)
            return
        }
        parent.sendEvent(forwarded)
    }
    
    private func translated(_ event: NSEvent, to parent: NSWindow) -> NSEvent? {
        if event.type == .scrollWheel {
            guard let cgEvent = event.cgEvent?.copy() else { return nil }
            let number = Int64(parent.windowNumber)
            cgEvent.setIntegerValueField(.mouseEventWindowUnderMousePointer, value: number)
            cgEvent.setIntegerValueField(.mouseEventWindowUnderMousePointerThatCanHandleThisEvent, value: number)
            return NSEvent(cgEvent: cgEvent)
        }
        let screenPoint = convertPoint(toScreen: event.locationInWindow)
        return NSEvent.mouseEvent(
            with: event.type,
            location: parent.convertPoint(fromScreen: screenPoint),
            modifierFlags: event.modifierFlags,
            timestamp: event.timestamp,
            windowNumber: parent.windowNumber,
            context: nil,
            eventNumber: event.eventNumber,
            clickCount: event.clickCount,
            pressure: event.pressure
        )
    }
}

/// An `NSHostingView` that returns `nil` from `hitTest` for empty overlay area so clicks
/// fall through to the window beneath; hits on real notification content are returned.
private final class PassthroughHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? {
        let result = super.hitTest(point)
        // A real AppKit subview was hit (e.g. an NSViewRepresentable): claim it.
        guard result === self else { return result }
        // SwiftUI content isn't exposed as NSView subviews, so `super.hitTest` returns
        // `self` for notification content and empty area alike. Tell them apart from the
        // layer tree instead (as the iOS 26 path does): a hit on the hosting view's own
        // layer means the point is over empty area. `point` is in the superview's
        // coordinate space, which is what `CALayer.hitTest` expects.
        guard let layer, let hitLayer = layer.hitTest(point), hitLayer !== layer else { return nil }
        return self
    }
}
#endif
