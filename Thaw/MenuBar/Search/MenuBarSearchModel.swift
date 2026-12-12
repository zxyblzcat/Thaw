//
//  MenuBarSearchModel.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Cocoa
import Combine
import Ifrit
import Observation

@MainActor
@Observable
final class MenuBarSearchModel {
    enum ItemID: Hashable {
        case header(MenuBarSection.Name)
        case item(MenuBarItemTag, windowID: CGWindowID?)
    }

    var searchText = ""
    var displayedItems = [SectionedListItem<ItemID>]()
    var selection: ItemID?
    private(set) var averageColorInfo: MenuBarAverageColorInfo?
    var editingItemTag: MenuBarItemTag?
    var editingItemWindowID: CGWindowID?
    var editingName: String = ""
    /// Bumped when an item is renamed, so the view reruns the search against the new name.
    var renameCount = 0

    @ObservationIgnored
    private var cancellables = Set<AnyCancellable>()

    /// Bumped on every capture and clear. A capture only writes its result if
    /// the value still matches, so a late completion can't clobber newer state.
    private var captureGeneration: Int = 0

    let fuse = Fuse(threshold: 0.5)

    func performSetup(with panel: MenuBarSearchPanel) {
        configureCancellables(with: panel)
    }

    private func configureCancellables(with panel: MenuBarSearchPanel) {
        var c = Set<AnyCancellable>()

        Self.captureScreens(
            screen: panel.publisher(for: \.screen),
            isVisible: panel.publisher(for: \.isVisible),
            scheduler: DispatchQueue.main,
            delay: .milliseconds(100)
        )
        .sink { [weak self] screen in
            Task { [weak self] in
                guard let self else { return }
                await self.updateAverageColorInfo(for: screen)
            }
        }
        .store(in: &c)

        // Free the color on close and invalidate any in-flight capture.
        panel.publisher(for: \.isVisible)
            .filter { !$0 }
            .sink { [weak self] _ in
                self?.clearAverageColorInfo()
            }
            .store(in: &c)

        // Display changes invalidate captures of the old screen geometry.
        NotificationCenter.default
            .publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in
                self?.clearAverageColorInfo()
            }
            .store(in: &c)

        cancellables = c
    }

    /// The screen to capture once screen and visibility have held together for delay, so a quick close cancels it.
    nonisolated static func captureScreens<Screen, S: Scheduler>(
        screen: some Publisher<Screen?, Never>,
        isVisible: some Publisher<Bool, Never>,
        scheduler: S,
        delay: S.SchedulerTimeType.Stride
    ) -> AnyPublisher<Screen, Never> {
        Publishers.CombineLatest(screen, isVisible)
            .debounce(for: delay, scheduler: scheduler)
            .compactMap { screen, isVisible in isVisible ? screen : nil }
            .eraseToAnyPublisher()
    }

    /// Clears averageColorInfo and invalidates any in-flight capture.
    private func clearAverageColorInfo() {
        captureGeneration += 1
        averageColorInfo = nil
    }

    private func updateAverageColorInfo(for screen: NSScreen) async {
        captureGeneration += 1
        let generation = captureGeneration
        let sample = await WallpaperColorProvider.sample(for: screen)
        guard captureGeneration == generation else { return }
        averageColorInfo = MenuBarAverageColorInfo(color: sample.color, source: .menuBarWindow)
    }
}
