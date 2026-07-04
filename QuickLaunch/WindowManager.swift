//
//  WindowManager.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//


import AppKit
import SwiftUI

final class WindowManager {

    static let shared = WindowManager()

    private var panel: NSPanel?

    func show() {

        if panel == nil {

            let contentView = ContentView()

            panel = NSPanel(
                contentRect: NSRect(
                    x: 0,
                    y: 0,
                    width: 700,
                    height: 500
                ),
                styleMask: [
                    .titled,
                    .fullSizeContentView
                ],
                backing: .buffered,
                defer: false
            )

            panel?.contentView =
                NSHostingView(rootView: contentView)

            panel?.isFloatingPanel = true
            panel?.level = .floating
            panel?.hidesOnDeactivate = true

            panel?.titleVisibility = .hidden
            panel?.titlebarAppearsTransparent = true
        }

        panel?.center()
        panel?.makeKeyAndOrderFront(nil)

        NSApp.activate(
            ignoringOtherApps: true
        )
        
        NotificationCenter.default.post(name: .refreshProjects, object: nil)
    }
}
