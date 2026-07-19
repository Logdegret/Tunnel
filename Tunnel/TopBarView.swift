//
//  TopBarView.swift
//  Tunnel
//
//  The macOS menu bar (top bar) dropdown content. Compact, fixed size.
//

import SwiftUI

struct TopBarView: View {
    var body: some View {
        TunnelContent(showsQuitButton: true)
            .frame(width: 300, height: 400)
    }
}

#Preview("Top Bar Dropdown") {
    TopBarView()
        .environmentObject(TunnelModel())
}
