//
//  AppPermissions.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Foundation
import Observation

/// The parts of AppPermissions views read, so previews can supply
/// lightweight stand-ins.
@MainActor
protocol PermissionsManaging: AnyObject, Observable {
    /// The state of the app's granted permissions.
    var permissionsState: AppPermissions.PermissionsState { get }

    /// The permissions required for full app functionality.
    var allPermissions: [Permission] { get }
}

/// A type that manages the permissions of the app.
@MainActor
@Observable
final class AppPermissions: PermissionsManaging {
    /// Keys to access individual permissions.
    enum PermissionKey {
        /// Identifies AppPermissions/accessibility.
        case accessibility
    }

    /// The state of the app's granted permissions.
    enum PermissionsState {
        /// The required permission hasn't been granted.
        case missing
        /// Every permission has been granted.
        case hasAll
    }

    let diagLog = DiagLog(category: "Permissions")

    /// The permission for Accessibility features.
    let accessibility = AccessibilityPermission()

    private(set) var permissionsState: PermissionsState = .missing

    /// The permissions required for full app functionality.
    var allPermissions: [Permission] {
        [accessibility]
    }

    /// The permissions required for basic app functionality.
    var requiredPermissions: [Permission] {
        allPermissions.filter(\.isRequired)
    }

    init() {
        self.updatePermissionsState()
        for permission in allPermissions {
            permission.onChange = { [weak self] in
                self?.updatePermissionsState()
            }
        }
    }

    private func updatePermissionsState() {
        permissionsState = allPermissions.allSatisfy(\.hasPermission) ? .hasAll : .missing
    }

    /// Stops running all permissions checks.
    func stopAllChecks() {
        diagLog.info("Stopping all permissions checks")
        for permission in allPermissions {
            permission.stopCheck()
        }
    }
}
