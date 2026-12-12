//
//  ScreenCapture.swift
//  Project: Thaw
//
//  Copyright (Ice) © 2023–2025 Jordan Baird
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import CoreGraphics
import Foundation

/// A namespace for screen capture operations. Screen recording is retired;
/// these entry points stay so callers compile but never request permission or
/// read pixels.
nonisolated enum ScreenCapture {
    static func checkPermissions() -> Bool { false }
    static func cachedCheckPermissions(reset _: Bool = false) -> Bool { false }
    static func requestPermissions() {}

    static func captureWindows(with _: [CGWindowID], screenBounds _: CGRect? = nil, option _: CGWindowImageOption = []) -> CGImage? { nil }
    static func captureWindow(with _: CGWindowID, screenBounds _: CGRect? = nil, option _: CGWindowImageOption = []) -> CGImage? { nil }
    static func captureWindowsAsync(with _: [CGWindowID], screenBounds _: CGRect? = nil, option _: CGWindowImageOption = []) async -> CGImage? { nil }
    static func captureWindowAsync(with _: CGWindowID, screenBounds _: CGRect? = nil, option _: CGWindowImageOption = []) async -> CGImage? { nil }
    static func captureScreenBelowWindow(
        excludingWindowID _: CGWindowID,
        screenBounds _: CGRect,
        displayID _: CGDirectDisplayID
    ) async throws -> CGImage? { nil }
}
