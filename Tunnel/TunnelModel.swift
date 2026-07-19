//
//  TunnelModel.swift
//  Tunnel
//
//  Shared UI state so the regular app window and the top-bar dropdown
//  stay in sync (they are separate Scenes and each get the same model).
//

import SwiftUI
import Combine
import AppKit

@MainActor
final class TunnelModel: ObservableObject {
    @Published var websiteURLs: String = ""
    @Published var isDarkMode: Bool = true
    @Published var selectedAppBundleIDs: Set<String> = []

    /// Lock duration the user picks; bind the time input to this. The lock
    /// ends at (start time + this many minutes).
    @Published var plannedDurationMinutes: Int = 30

    /// True while a blocking session is active.
    @Published private(set) var isBlocking: Bool = false

    /// When the current lock ends; nil when not blocking.
    @Published private(set) var blockEndDate: Date?

    /// Token for the "app launched" observer, held only while blocking.
    private var launchObserver: NSObjectProtocol?
    /// One-shot timer that ends the session when the lock window elapses.
    private var autoStopTimer: Timer?

    /// UserDefaults keys. `endDateKey` is also read by the app's termination
    /// guard (AppDelegate) to refuse Quit while a lock is active.
    nonisolated static let endDateKey = "tunnel.blockEndDate"
    private static let bundleIDsKey = "tunnel.blockedBundleIDs"
    private static let hostnamesKey = "tunnel.blockedHostnames"

    init() {
        // The session is persisted, so decide at launch whether to resume it.
        if let end = UserDefaults.standard.object(forKey: Self.endDateKey) as? Date,
           Date() < end {
            // Still inside the lock window (after a crash, force-quit, or
            // reboot) → re-arm everything for the remaining time.
            resumeBlocking(until: end)
        } else {
            // Window elapsed or never set → drop any stale persisted session
            // and clear a leftover /etc/hosts block so nothing stays blocked.
            clearPersistedSession()
            Task.detached {
                if Self.hostsBlockPresent() { Self.removeWebsiteBlock() }
            }
        }
    }

    var backgroundColor: Color { isDarkMode ? .black : .white }
    var textColor: Color { isDarkMode ? .white : .black }
    var secondaryTextColor: Color { isDarkMode ? .gray : .secondary }

    /// Start is allowed once there's at least one app or website to block.
    var canStartBlocking: Bool {
        !selectedAppBundleIDs.isEmpty
            || !websiteURLs.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// True while the lock window is active. Quitting and stopping are refused
    /// during this time — this is what makes the app "uncloseable".
    var isLocked: Bool {
        guard let blockEndDate else { return false }
        return Date() < blockEndDate
    }

    // MARK: - Blocking

    func toggleBlocking() {
        isBlocking ? stopBlocking() : startBlocking()
    }

    /// Begins a timed blocking session and locks the app until it ends:
    /// quits selected apps, watches for future launches and quits those too,
    /// and redirects the listed websites to 127.0.0.1 via /etc/hosts.
    func startBlocking() {
        guard canStartBlocking, !isBlocking else { return }

        let end = Date().addingTimeInterval(TimeInterval(max(1, plannedDurationMinutes) * 60))
        let hosts = blockedHostnames()

        // Persist enough to resume the session if the app is killed or rebooted.
        UserDefaults.standard.set(end, forKey: Self.endDateKey)
        UserDefaults.standard.set(Array(selectedAppBundleIDs), forKey: Self.bundleIDsKey)
        UserDefaults.standard.set(hosts, forKey: Self.hostnamesKey)

        arm(until: end, hosts: hosts)
    }

    /// Re-arms a session that was still active at launch, for its remaining
    /// time, using the persisted app and website lists.
    private func resumeBlocking(until end: Date) {
        selectedAppBundleIDs = Set(UserDefaults.standard.stringArray(forKey: Self.bundleIDsKey) ?? [])
        let hosts = UserDefaults.standard.stringArray(forKey: Self.hostnamesKey) ?? []
        arm(until: end, hosts: hosts)
    }

    /// Shared arming logic for both a fresh start and a resume.
    private func arm(until end: Date, hosts: [String]) {
        isBlocking = true
        blockEndDate = end

        terminateBlockedApps()
        startLaunchObserver()

        if !hosts.isEmpty {
            Task.detached {
                // On resume the block may already be present; only re-apply
                // (and prompt for admin) if it's actually missing.
                if !Self.hostsBlockPresent() { Self.applyWebsiteBlock(hosts: hosts) }
            }
        }

        scheduleAutoStop(at: end)
    }

    /// Ends the session — but only once the lock window has elapsed.
    func stopBlocking() {
        guard !isLocked else { return }
        endSession()
    }

    /// Watches for app launches during a session and quits blocked ones.
    private func startLaunchObserver() {
        launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            // Pull out the (Sendable) bundle ID here, then hop to the main
            // actor to touch model state. Avoids MainActor.assumeIsolated,
            // whose executor check can trap even on the main queue.
            guard
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                let bundleID = app.bundleIdentifier
            else { return }

            Task { @MainActor in
                self?.terminateIfBlocked(bundleID: bundleID)
            }
        }
    }

    /// Schedules the one-shot timer that ends the session when time is up.
    private func scheduleAutoStop(at end: Date) {
        autoStopTimer?.invalidate()
        autoStopTimer = Timer.scheduledTimer(
            withTimeInterval: max(0, end.timeIntervalSinceNow),
            repeats: false
        ) { [weak self] _ in
            Task { @MainActor in self?.endSession() }
        }
    }

    /// Tears everything down and lifts the block. Bypasses the lock guard, so
    /// only call from stopBlocking() (after its check) or the auto-stop timer.
    private func endSession() {
        isBlocking = false
        blockEndDate = nil

        autoStopTimer?.invalidate()
        autoStopTimer = nil

        if let launchObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(launchObserver)
            self.launchObserver = nil
        }

        clearPersistedSession()
        Task.detached { Self.removeWebsiteBlock() }
    }

    private func clearPersistedSession() {
        UserDefaults.standard.removeObject(forKey: Self.endDateKey)
        UserDefaults.standard.removeObject(forKey: Self.bundleIDsKey)
        UserDefaults.standard.removeObject(forKey: Self.hostnamesKey)
    }

    /// Force-quits a just-launched app if it's on the block list.
    private func terminateIfBlocked(bundleID: String) {
        guard isBlocking, selectedAppBundleIDs.contains(bundleID) else { return }
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
            app.forceTerminate()
        }
    }

    /// Force-quits every currently running instance of the selected apps.
    private func terminateBlockedApps() {
        for bundleID in selectedAppBundleIDs {
            for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
                app.forceTerminate()
            }
        }
    }

    // MARK: - Website blocking (/etc/hosts)

    /// Markers that delimit our block so we can add/remove it cleanly.
    nonisolated private static let hostsStartMarker = "# TUNNEL BLOCK START"
    nonisolated private static let hostsEndMarker = "# TUNNEL BLOCK END"

    /// Parses the free-text URL field into a clean, de-duplicated list of
    /// hostnames (each with and without a `www.` prefix). Anything that
    /// isn't a valid hostname is dropped — this is also the safety filter
    /// that keeps user input from injecting into the privileged shell call.
    private func blockedHostnames() -> [String] {
        let separators = CharacterSet(charactersIn: " ,;\n\t\r")
        let tokens = websiteURLs.lowercased()
            .components(separatedBy: separators)
            .filter { !$0.isEmpty }

        var hosts: Set<String> = []
        for token in tokens {
            var host = token
            if let schemeRange = host.range(of: "://") {
                host = String(host[schemeRange.upperBound...])
            }
            if let slash = host.firstIndex(of: "/") {
                host = String(host[..<slash])
            }
            if let colon = host.firstIndex(of: ":") {
                host = String(host[..<colon])
            }

            guard Self.isValidHostname(host) else { continue }

            hosts.insert(host)
            if host.hasPrefix("www.") {
                hosts.insert(String(host.dropFirst(4)))
            } else {
                hosts.insert("www." + host)
            }
        }
        return hosts.sorted()
    }

    /// Strict hostname check: letters, digits, dots and hyphens only, with
    /// at least one dot. Rejects anything a shell could interpret.
    private static func isValidHostname(_ host: String) -> Bool {
        guard !host.isEmpty, host.count <= 253, host.contains(".") else { return false }
        let allowed = CharacterSet(charactersIn:
            "abcdefghijklmnopqrstuvwxyz0123456789.-")
        return host.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    /// Writes the redirect block to /etc/hosts (root) and flushes DNS.
    nonisolated private static func applyWebsiteBlock(hosts: [String]) {
        var lines = [hostsStartMarker]
        for host in hosts {
            lines.append("127.0.0.1 \(host)")
            lines.append("::1 \(host)")
        }
        lines.append(hostsEndMarker)
        let block = lines.joined(separator: "\n") + "\n"

        // Stage the block in a temp file we own, so no user-derived text is
        // interpolated into the privileged command — only a fixed path is.
        let tmpPath = (NSTemporaryDirectory() as NSString)
            .appendingPathComponent("tunnel-hosts-block.txt")
        guard (try? block.write(toFile: tmpPath, atomically: true, encoding: .utf8)) != nil
        else { return }

        let script = [
            removeBlockCommand,
            "/bin/cat '\(tmpPath)' >> /etc/hosts",
            flushDNSCommand
        ].joined(separator: "; ")

        runPrivileged(script)
    }

    /// True if a Tunnel block is currently present in /etc/hosts. Readable
    /// without root, so it's safe to check before prompting for admin.
    nonisolated private static func hostsBlockPresent() -> Bool {
        guard let contents = try? String(contentsOfFile: "/etc/hosts", encoding: .utf8)
        else { return false }
        return contents.contains(hostsStartMarker)
    }

    /// Removes our redirect block from /etc/hosts and flushes DNS.
    nonisolated private static func removeWebsiteBlock() {
        let script = [removeBlockCommand, flushDNSCommand].joined(separator: "; ")
        runPrivileged(script)
    }

    nonisolated private static var removeBlockCommand: String {
        "/usr/bin/sed -i '' '/\(hostsStartMarker)/,/\(hostsEndMarker)/d' /etc/hosts"
    }

    nonisolated private static var flushDNSCommand: String {
        "/usr/bin/dscacheutil -flushcache; /usr/bin/killall -HUP mDNSResponder"
    }

    /// Runs a shell command as root via the native macOS auth prompt.
    /// Blocks until the command finishes, so call this off the main actor.
    @discardableResult
    nonisolated private static func runPrivileged(_ shellScript: String) -> Bool {
        let escaped = shellScript
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let appleScript = "do shell script \"\(escaped)\" with administrator privileges"

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", appleScript]
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}
