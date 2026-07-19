import AppKit

struct InstalledApp: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let bundleID: String
    let url: URL
    let icon: NSImage
}

func getInstalledApps() -> [InstalledApp] {
    let fileManager = FileManager.default
    var apps: [InstalledApp] = []
    
    let searchPaths = [
        "/Applications",
        "/System/Applications",
        "\(NSHomeDirectory())/Applications"
    ]
    
    for path in searchPaths {
        guard let contents = try? fileManager.contentsOfDirectory(atPath: path) else { continue }
        
        for item in contents where item.hasSuffix(".app") {
            let fullPath = "\(path)/\(item)"
            let url = URL(fileURLWithPath: fullPath)
            
            guard let bundle = Bundle(url: url),
                  let bundleID = bundle.bundleIdentifier else { continue }
            
            let name = (bundle.infoDictionary?["CFBundleName"] as? String)
                ?? item.replacingOccurrences(of: ".app", with: "")
            
            let icon = NSWorkspace.shared.icon(forFile: fullPath)
            
            apps.append(InstalledApp(name: name, bundleID: bundleID, url: url, icon: icon))
        }
    }
    
    return apps.sorted { $0.name.lowercased() < $1.name.lowercased() }
}
