//
//  MenuBarLayoutSettingsPane.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

struct MenuBarLayoutSettingsPane: View {
    @Environment(AppState.self) var appState: AppState
    let itemManager: MenuBarItemManager
    @Bindable var advancedSettings: AdvancedSettings

    @State private var isAdvancedExpanded = false

    var body: some View {
        // Arranging needs Accessibility. The bars show app icons.
        if appState.menuBarManager.isMenuBarHiddenBySystemUserDefaults {
            cannotArrange
        } else {
            IceForm {
                LayoutBarsSection(itemManager: itemManager)
                spacersCard
                MenuBarLayoutGroupsSection()
                layoutSectionsCard
                advancedLayoutControlsCard
                LayoutResetControls(
                    itemManager: itemManager,
                    controlItemsDisabled: itemManager.areControlItemsMissing,
                    alwaysHiddenEnabled: appState.settings.advanced.enableAlwaysHiddenSection
                )
            }
        }
    }

    private var layoutSectionsCard: some View {
        IceSection("Sections") {
            Toggle(
                "Enable the always-hidden section",
                isOn: $advancedSettings.enableAlwaysHiddenSection
            )
            sectionDividerStyle
        }
    }

    private var spacersCard: some View {
        IceSection("Spacers") {
            ForEach(appState.spacerManager.spacers) { spacer in
                LabeledContent {
                    HStack(spacing: 12) {
                        ColorPicker(
                            "Spacer color",
                            selection: Binding(
                                get: { spacer.color.map { Color(cgColor: $0.cgColor) } ?? .clear },
                                set: { newColor in
                                    appState.spacerManager.setColor(NSColor(newColor).cgColor, for: spacer.id)
                                }
                            ),
                            supportsOpacity: true
                        )
                        .labelsHidden()
                        .help("Fill the spacer with a color. Fully transparent renders as an empty gap.")
                        IceSlider(
                            value: Binding(
                                get: { Double(spacer.width) },
                                set: { appState.spacerManager.setWidth(CGFloat($0), for: spacer.id) }
                            ),
                            in: Double(MenuBarSpacer.minWidth) ... Double(MenuBarSpacer.maxWidth),
                            step: 4
                        ) {
                            Text(verbatim: "\(Int(spacer.width)) pt")
                                .monospacedDigit()
                        }
                        Button(role: .destructive) {
                            appState.spacerManager.removeSpacer(id: spacer.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.thawInline)
                        .help("Remove this spacer")
                        .accessibilityLabel("Remove this spacer")
                    }
                } label: {
                    Text("Spacer")
                }
            }

            Button("Add Spacer") {
                appState.spacerManager.addSpacer()
            }
            .buttonStyle(.thawSecondary)
            .annotation("Inserts an empty gap item into the menu bar. Position it like any other item — hold \u{2318} Command and drag it in the menu bar.")
        }
    }

    private var advancedLayoutControlsCard: some View {
        IceSection {
            DisclosureGroup("Advanced layout controls", isExpanded: $isAdvancedExpanded) {
                alwaysUseAppIconForMenuBarItems
                automaticArrangementEnabled
                enableMenuBarItemOverflow
                if advancedSettings.enableMenuBarItemOverflow {
                    useThawBarOnNotchOverflow
                }
            }
        }
        .onChange(of: appState.navigationState.requestedSettingsDisclosure, initial: true) { _, _ in
            if SettingsSearchNavigation.consumeDisclosure(
                .advancedLayoutControls,
                navigationState: appState.navigationState
            ) {
                isAdvancedExpanded = true
            }
        }
    }

    /// Both strings reuse existing catalog keys verbatim so they ship
    /// translated. The trailing period in the toggle label is the catalog's.
    private var alwaysUseAppIconForMenuBarItems: some View {
        Toggle(
            "Show app icons instead of live previews",
            isOn: $advancedSettings.alwaysUseAppIconForMenuBarItems
        )
        .annotation {
            Text("Draw each menu bar item as its app's icon everywhere \(Constants.displayName) shows it. Items whose app cannot be identified keep their live preview.")
                .padding(.trailing, 75)
        }
    }

    private var automaticArrangementEnabled: some View {
        Toggle(
            "Arrange menu bar items.",
            isOn: $advancedSettings.automaticArrangementEnabled
        )
        .annotation {
            Text("Items can also be arranged by ⌘ Command + dragging them in the menu bar.")
                .padding(.trailing, 75)
        }
    }

    private var enableMenuBarItemOverflow: some View {
        Toggle(
            "Enable menu bar item overflow",
            isOn: $advancedSettings.enableMenuBarItemOverflow
        )
        .annotation {
            Text(
                """
                Move menu bar items from the visible section into the hidden \
                section when they don't fit beside the notch on a notched \
                display. Disable to keep the saved profile layout exactly as \
                authored even when items would otherwise be pushed under the \
                notch.
                """
            )
            .padding(.trailing, 75)
        }
    }

    private var useThawBarOnNotchOverflow: some View {
        Toggle(
            "Use the Thaw Bar while items are overflowed",
            isOn: $advancedSettings.useThawBarOnNotchOverflow
        )
        .annotation {
            Text(
                """
                Reveal hidden items through the Thaw Bar while overflow has items \
                ejected. The visible row has no room left beside the notch at that \
                point, so expanding the hidden section inline cannot show them. \
                Disable to always follow the per-display Thaw Bar setting.
                """
            )
            .padding(.trailing, 75)
        }
    }

    private var sectionDividerStyle: some View {
        IcePicker("Section divider style", selection: $advancedSettings.sectionDividerStyle) {
            ForEach(SectionDividerStyle.allCases) { style in
                Text(style.localized).tag(style)
            }
        }
    }

    private var cannotArrange: some View {
        Text("\(Constants.displayName) cannot arrange menu bar items in automatically hidden menu bars.")
            .font(.title3)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}
