//
//  MenuBarItemImageCache+LiveRefresh.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Cocoa

extension MenuBarItemImageCache {
    // MARK: Live Refresh

    /// Snapshot of navigation state read in a single MainActor hop.
    struct NavigationStateSnapshot {
        let isIceBarPresented: Bool
        let isSearchPresented: Bool
        let isAppFrontmost: Bool
        let isSettingsPresented: Bool
        let settingsNavigationIdentifier: SettingsNavigationIdentifier?
        let isItemHotkeyListExpanded: Bool
        let prefersAppIcon: Bool
    }

    /// Builds a NavigationStateSnapshot in a single MainActor hop.
    @MainActor
    func makeNavigationStateSnapshot() -> NavigationStateSnapshot {
        guard let appState else {
            return NavigationStateSnapshot(
                isIceBarPresented: false,
                isSearchPresented: false,
                isAppFrontmost: false,
                isSettingsPresented: false,
                settingsNavigationIdentifier: nil,
                isItemHotkeyListExpanded: false,
                prefersAppIcon: false
            )
        }
        return NavigationStateSnapshot(
            isIceBarPresented: appState.navigationState.isIceBarPresented,
            isSearchPresented: appState.navigationState.isSearchPresented,
            isAppFrontmost: appState.navigationState.isAppFrontmost,
            isSettingsPresented: appState.navigationState.isSettingsPresented,
            settingsNavigationIdentifier: appState.navigationState.settingsNavigationIdentifier,
            isItemHotkeyListExpanded: isItemHotkeyListExpanded,
            prefersAppIcon: appState.settings.advanced.alwaysUseAppIconForMenuBarItems
        )
    }

    /// A background capture runs only for a visible consumer, or when requested
    /// while the layout pane is open (#759).
    static nonisolated func shouldAllowBackgroundCapture(
        hasVisibleConsumer: Bool,
        allowBackgroundCapture: Bool,
        isSettingsPaneOpen: Bool
    ) -> Bool {
        hasVisibleConsumer || (allowBackgroundCapture && isSettingsPaneOpen)
    }

    /// Returns the identifiers a section needs in the next live capture.
    ///
    /// Visible consumers and global attention take the whole section; trigger-only
    /// demand is intersected with it so unrelated icons stay out of the batch.
    static nonisolated func requiredCaptureIdentifiers(
        availableIdentifiers: some Sequence<String>,
        consumerNeedsWholeSection: Bool,
        globalAttentionNeedsWholeSection: Bool,
        attentionTriggerIdentifiers: Set<String>
    ) -> Set<String> {
        let available = Set(availableIdentifiers)
        if consumerNeedsWholeSection || globalAttentionNeedsWholeSection {
            return available
        }
        return available.intersection(attentionTriggerIdentifiers)
    }

    /// Refreshes the cache for currently visible consumers, or keeps a warm
    /// background snapshot ready for the layout settings pane when no consumer
    /// is visible.
    func refreshVisibleConsumersOrPrewarmLayoutCache(allowBackgroundCapture: Bool = false) async {
        guard appState != nil else {
            return
        }

        let nav = await MainActor.run {
            makeNavigationStateSnapshot()
        }

        let hasVisibleConsumer = hasVisibleCaptureConsumer(nav: nav)

        // Background capture is gated by isSettingsPaneOpen (#759).
        guard Self.shouldAllowBackgroundCapture(
            hasVisibleConsumer: hasVisibleConsumer,
            allowBackgroundCapture: allowBackgroundCapture,
            isSettingsPaneOpen: isSettingsPaneOpen
        ) else {
            return
        }

        if hasVisibleConsumer {
            await updateCache(nav: nav)
        } else {
            await updateCache(
                sections: MenuBarSection.Name.allCases,
                allowBackgroundCapture: true,
                nav: nav
            )
        }
    }

    func hasVisibleCaptureConsumer(nav: NavigationStateSnapshot) -> Bool {
        // App-icon mode renders no capture, so no visible consumer needs one.
        if nav.prefersAppIcon {
            return false
        }
        if nav.isIceBarPresented || nav.isSearchPresented {
            return true
        }

        guard nav.isAppFrontmost, nav.isSettingsPresented else {
            return false
        }
        switch nav.settingsNavigationIdentifier {
        case .menuBarLayout:
            return true
        case .hotkeys:
            // Read from the snapshot so it stays race-free off the main actor.
            return nav.isItemHotkeyListExpanded
        default:
            return false
        }
    }

    @MainActor
    func hasVisibleCaptureConsumer() -> Bool {
        guard let appState else {
            return false
        }
        let nav = NavigationStateSnapshot(
            isIceBarPresented: appState.navigationState.isIceBarPresented,
            isSearchPresented: appState.navigationState.isSearchPresented,
            isAppFrontmost: appState.navigationState.isAppFrontmost,
            isSettingsPresented: appState.navigationState.isSettingsPresented,
            settingsNavigationIdentifier: appState.navigationState.settingsNavigationIdentifier,
            isItemHotkeyListExpanded: isItemHotkeyListExpanded,
            prefersAppIcon: appState.settings.advanced.alwaysUseAppIconForMenuBarItems
        )
        return hasVisibleCaptureConsumer(nav: nav)
    }

    @MainActor
    func startLiveRefreshIfNeeded() {
        liveRefreshTask?.cancel()
        liveRefreshTask = nil
    }
}
