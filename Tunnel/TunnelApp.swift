//
//  TunnelApp.swift
//  Tunnel
//
//  Created by Logan Kao on 6/30/26.
//

import SwiftUI
import AppKit

/// Refuses to quit while a lock is active, so ⌘Q, the Quit menu, and the
/// "Quit Tunnel" button (all of which route through NSApplication.terminate)
/// are blocked until the designated time ends. Reads the persisted end date
/// directly, keeping the delegate decoupled from the model.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if let end = UserDefaults.standard.object(forKey: TunnelModel.endDateKey) as? Date,
           Date() < end {
            return .terminateCancel
        }
        return .terminateNow
    }
}

@main
struct TunnelApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    // Owned by the App so the shared state outlives any single window
    // (the regular window and the menu bar dropdown share this model).
    @StateObject private var model = TunnelModel()

    var body: some Scene {
        // Regular, resizable app window.
        WindowGroup("Tunnel") {
            AppView()
                .environmentObject(model)
                
        }
        .windowResizability(.contentMinSize)

        
        MenuBarExtra("Tunnel", image: "ghost-skater-menubar") {
            TopBarView()
                .environmentObject(model)
            
        }
        .menuBarExtraStyle(.window)
    }
}
