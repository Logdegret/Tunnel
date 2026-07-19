//
//  TunnelContent.swift
//  Tunnel
//
//  The shared form used by both AppView (regular window) and
//  TopBarView (menu bar dropdown).
//

import SwiftUI

struct TunnelContent: View {
    @EnvironmentObject private var model: TunnelModel
    

    /// The menu bar dropdown shows a Quit button; the regular window does not.
    var showsQuitButton: Bool = false

    /// Preset lock durations (minutes) offered in the picker.
    private let durationOptions = [15, 30, 45, 60, 90, 120, 180, 240]

    private func durationLabel(_ minutes: Int) -> String {
        let hours = minutes / 60, mins = minutes % 60
        switch (hours, mins) {
        case (0, _): return "\(mins) min"
        case (_, 0): return hours == 1 ? "1 hour" : "\(hours) hours"
        default: return "\(hours) hr \(mins) min"
        }
    }

    var body: some View {
        ZStack {
            model.backgroundColor
                .ignoresSafeArea()

            VStack(spacing: 0) {

                HStack {
                    Image("ghost-skater")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24, alignment: .center)
                        .foregroundStyle(model.textColor)
                        .padding(.leading)
                        

                    Text("Tunnel")
                        .font(.custom("Qwigley-Regular", size: 22))
                        .padding(.vertical)
                        .foregroundStyle(model.textColor)

                    Spacer()

                    Toggle(isOn: $model.isDarkMode) {
                        Text("Dark Mode")
                            .foregroundStyle(model.textColor)
                    }
                    .toggleStyle(.switch)
                    .font(.caption)
                    .padding(.trailing, 20)
                }

                Text("Welcome Back!")
                    .font(.system(.title, design: .serif))
                    .padding()
                    .foregroundStyle(model.textColor)

                TextField("Website URLs", text: $model.websiteURLs)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .foregroundColor(model.textColor)
                    .colorScheme(model.isDarkMode ? .dark : .light)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(model.isDarkMode ? Color.gray.opacity(0.25) : Color.gray.opacity(0.12))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(model.isDarkMode ? Color.white.opacity(0.25) : Color.black.opacity(0.2))
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)

                DropdownMenuView()
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)

                // How long the lock lasts. Hidden while locked, since it can't
                // be changed mid-session.
                if !model.isLocked {
                    HStack {
                        Text("Block for")
                            .foregroundStyle(model.textColor)

                        Spacer()

                        Picker("", selection: $model.plannedDurationMinutes) {
                            ForEach(durationOptions, id: \.self) { minutes in
                                Text(durationLabel(minutes)).tag(minutes)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .fixedSize()
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }

                Spacer()

                if model.isLocked, let end = model.blockEndDate {
                    // Locked: show a live countdown; no way to stop early.
                    VStack(spacing: 2) {
                        Text("Locked")
                            .foregroundStyle(.red)
                        Text(timerInterval: Date()...end, countsDown: true)
                            .monospacedDigit()
                            .foregroundStyle(model.secondaryTextColor)
                    }
                    .padding(.vertical)
                } else {
                    Button("Start") {
                        model.startBlocking()
                    }
                    .disabled(!model.canStartBlocking)
                    .padding(.vertical)
                    .foregroundStyle(.green)
                }

                // Quitting is disabled while locked (the app also refuses to
                // terminate), so only offer Quit when the lock is inactive.
                if showsQuitButton && !model.isLocked {
                    Button("Quit Tunnel") {
                        NSApplication.shared.terminate(nil)
                    }
                    .padding(.bottom)
                    .foregroundStyle(model.textColor)
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.isDarkMode)
        .preferredColorScheme(model.isDarkMode ? .dark : .light)
    }
    
}
    

#Preview("Shared Content") {
    TunnelContent(showsQuitButton: true)
        .environmentObject(TunnelModel())
        .frame(width: 300, height: 400)
        
}


