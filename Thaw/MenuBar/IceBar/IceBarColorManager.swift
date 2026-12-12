//
//  IceBarColorManager.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Combine
import Observation
import SwiftUI

/// Samples the menu bar / wallpaper strip under the Thaw Bar for icon contrast.
///
/// Samples whichever screen the panel is on, not just the main display.
@MainActor
@Observable
final class IceBarColorManager {
    private(set) var colorInfo: MenuBarAverageColorInfo?

    @ObservationIgnored
    private weak var iceBarPanel: IceBarPanel?

    @ObservationIgnored
    private var cancellables = Set<AnyCancellable>()

    /// Active only while the Thaw Bar is visible.
    @ObservationIgnored
    private var periodicRefreshCancellable: AnyCancellable?

    @ObservationIgnored
    private var colorGeneration = 0

    func performSetup(with iceBarPanel: IceBarPanel) {
        self.iceBarPanel = iceBarPanel
        configureCancellables()
    }

    private func configureCancellables() {
        stopPeriodicRefresh()
        var c = Set<AnyCancellable>()

        if let iceBarPanel {
            iceBarPanel.publisher(for: \.screen)
                .receive(on: DispatchQueue.main)
                .sink { [weak self, weak iceBarPanel] screen in
                    guard let self, let screen, let iceBarPanel, iceBarPanel.isVisible else {
                        return
                    }
                    // Drop the previous display's sample before the new capture
                    // lands so icon contrast cannot briefly reuse the old screen.
                    self.invalidateColorInfo()
                    let frame = iceBarPanel.frame
                    Task { [weak self] in
                        guard let self else { return }
                        await self.refresh(with: frame, screen: screen)
                    }
                }
                .store(in: &c)

            iceBarPanel.publisher(for: \.frame)
                .throttle(for: 0.1, scheduler: DispatchQueue.main, latest: true)
                .sink { [weak self, weak iceBarPanel] frame in
                    guard
                        let self,
                        let iceBarPanel,
                        let screen = iceBarPanel.screen,
                        iceBarPanel.isVisible
                    else {
                        return
                    }
                    Task { [weak self] in
                        guard let self else { return }
                        await self.refresh(with: frame, screen: screen)
                    }
                }
                .store(in: &c)

            Publishers.Merge3(
                NSWorkspace.shared.notificationCenter
                    .publisher(for: NSWorkspace.activeSpaceDidChangeNotification)
                    .replace(with: ()),
                NotificationCenter.default
                    .publisher(for: NSApplication.didChangeScreenParametersNotification)
                    .replace(with: ()),
                DistributedNotificationCenter.default()
                    .publisher(for: DistributedNotificationCenter.interfaceThemeChangedNotification)
                    .replace(with: ())
            )
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak iceBarPanel] in
                guard let self else {
                    return
                }
                // Also invalidates any in-flight capture.
                guard
                    let iceBarPanel,
                    iceBarPanel.isVisible,
                    let screen = iceBarPanel.screen
                else {
                    return
                }
                let frame = iceBarPanel.frame
                Task { [weak self] in
                    guard let self else { return }
                    await self.refresh(with: frame, screen: screen)
                }
            }
            .store(in: &c)

            iceBarPanel.publisher(for: \.isVisible)
                .removeDuplicates()
                .receive(on: DispatchQueue.main)
                .sink { [weak self, weak iceBarPanel] isVisible in
                    guard let self else { return }
                    if isVisible {
                        if let iceBarPanel, let screen = iceBarPanel.screen {
                            let frame = iceBarPanel.frame
                            Task { [weak self] in
                                guard let self else { return }
                                await self.refresh(with: frame, screen: screen)
                            }
                        }
                        self.startPeriodicRefresh(for: iceBarPanel)
                    } else {
                        self.stopPeriodicRefresh()
                    }
                }
                .store(in: &c)
        }

        cancellables = c
    }

    private func startPeriodicRefresh(for iceBarPanel: IceBarPanel?) {
        stopPeriodicRefresh()
        periodicRefreshCancellable = Timer.publish(every: 5, tolerance: 1, on: .main, in: .default)
            .autoconnect()
            .sink { [weak self, weak iceBarPanel] _ in
                guard
                    let self,
                    let iceBarPanel,
                    iceBarPanel.isVisible,
                    let screen = iceBarPanel.screen
                else {
                    return
                }
                let frame = iceBarPanel.frame
                Task { [weak self] in
                    guard let self else { return }
                    await self.refresh(with: frame, screen: screen)
                }
            }
    }

    private func stopPeriodicRefresh() {
        periodicRefreshCancellable?.cancel()
        periodicRefreshCancellable = nil
    }

    /// The horizontal position (0...1) of the bar's center within the screen.
    ///
    /// A full-width bar collapses the inset frame to zero width, so the guard
    /// falls back to the middle instead of dividing into NaN.
    static func colorSamplePercentage(frame: CGRect, screenFrame: CGRect) -> CGFloat {
        let insetScreenFrame = screenFrame.insetBy(dx: frame.width / 2, dy: 0)
        guard insetScreenFrame.width > 0 else {
            return 0.5
        }
        return ((frame.midX - insetScreenFrame.minX) / insetScreenFrame.width).clamped(to: 0 ... 1)
    }

    func updateAllProperties(with frame: CGRect, screen: NSScreen) {
        // Synchronous so IceBar.show doesn't go async.
        Task { [weak self] in
            guard let self else { return }
            await self.refresh(with: frame, screen: screen)
        }
    }

    /// So a cross-display open can't reuse the previous screen's brightness.
    func invalidateColorInfo() {
        colorGeneration += 1
        colorInfo = nil
    }

    /// Samples the wallpaper band for the panel's position and rewrites colorInfo.
    func refresh(with frame: CGRect, screen: NSScreen) async {
        colorGeneration += 1
        let generation = colorGeneration
        let percentage = Self.colorSamplePercentage(frame: frame, screenFrame: screen.frame)
        let sample = await WallpaperColorProvider.sample(for: screen, widthFraction: percentage)
        guard generation == colorGeneration else { return }
        let next = MenuBarAverageColorInfo(color: sample.color, source: .menuBarWindow)
        if colorInfo != next { colorInfo = next }
    }
}
