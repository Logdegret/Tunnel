//
//  AppView.swift
//  Tunnel
//
//  The regular (resizable) app window. Same controls as the top-bar
//  dropdown, laid out for a full window.
//

import SwiftUI

struct AppView: View {
    var body: some View {
        TunnelContent(showsQuitButton: true)
            .frame(minWidth: 480, minHeight: 560)
    }
}

#Preview("Regular App Window") {
    AppView()
        .environmentObject(TunnelModel())
}
