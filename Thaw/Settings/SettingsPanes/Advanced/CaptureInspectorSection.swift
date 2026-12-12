//
//  CaptureInspectorSection.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Explains what Thaw can see. Thaw 2 no longer captures the screen; hidden
/// items are shown with their app icons.
struct CaptureInspectorSection: View {
    var body: some View {
        IceSection {
            Text("What \(Constants.displayName) Sees")
        } content: {
            Text("\(Constants.displayName) does not capture the screen. Menu bar items are shown with their app icons, and nothing is read from the display or saved to disk.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
