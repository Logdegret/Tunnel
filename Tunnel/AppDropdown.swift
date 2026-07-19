//
//  AppDropdown.swift
//  Tunnel
//
//  Created by Logan Kao on 7/9/26.
//
import SwiftUI

struct DropdownMenuView: View {
    @EnvironmentObject private var model: TunnelModel
    @State private var apps: [InstalledApp] = []
    @State private var isPresented = false

    /// The installed apps the user has selected, in display order.
    private var selectedApps: [InstalledApp] {
        apps.filter { model.selectedAppBundleIDs.contains($0.bundleID) }
    }

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            HStack {
                labelContent

                Spacer()

                Image(systemName: "chevron.down")
                    .font(.caption)
                    .foregroundStyle(model.secondaryTextColor)
            }
            .frame(maxWidth: .infinity, minHeight: 20)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(nsColor: .controlBackgroundColor))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(model.isDarkMode ? Color.white.opacity(0.25) : Color.black.opacity(0.2))
            )
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            appChecklist
        }
        .onAppear {
            if apps.isEmpty {
                apps = getInstalledApps()
            }
        }
    }

    /// The collapsed label: a few icons + a summary, or a placeholder.
    @ViewBuilder
    private var labelContent: some View {
        let selected = selectedApps
        if selected.isEmpty {
            Text("Select apps")
                .foregroundStyle(model.secondaryTextColor)
        } else {
            HStack(spacing: 4) {
                ForEach(selected.prefix(3)) { app in
                    Image(nsImage: app.icon)
                        .resizable()
                        .frame(width: 18, height: 18)
                }

                Text(summaryText(for: selected))
                    .lineLimit(1)
            }
        }
    }

    private func summaryText(for selected: [InstalledApp]) -> String {
        if selected.count == 1 {
            return selected[0].name
        }
        return "\(selected.count) apps selected"
    }

    /// The scrollable, toggleable list shown in the popover.
    private var appChecklist: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(apps) { app in
                    let isSelected = model.selectedAppBundleIDs.contains(app.bundleID)
                    Button {
                        toggle(app)
                    } label: {
                        HStack {
                            Image(nsImage: app.icon)
                                .resizable()
                                .frame(width: 18, height: 18)

                            Text(app.name)
                                .lineLimit(1)

                            Spacer()

                            Image(systemName: "checkmark")
                                .font(.caption.weight(.bold))
                                .opacity(isSelected ? 1 : 0)
                        }
                        .contentShape(Rectangle())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 6)
            
        }
        .frame(width: 260, height: 320)
    }

    private func toggle(_ app: InstalledApp) {
        if model.selectedAppBundleIDs.contains(app.bundleID) {
            model.selectedAppBundleIDs.remove(app.bundleID)
        } else {
            model.selectedAppBundleIDs.insert(app.bundleID)
        }
    }
}

#Preview("App Dropdown") {
    DropdownMenuView()
        .environmentObject(TunnelModel())
        .frame(width: 260)
        .padding()
        
}
