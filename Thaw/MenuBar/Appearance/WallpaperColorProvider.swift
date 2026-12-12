//
//  WallpaperColorProvider.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import os.lock

/// Samples the desktop picture from its file, so no screen recording is needed.
/// The result is an approximation: a dynamic wallpaper contributes only its
/// first frame, and the menu bar's own compositing is not visible in the file.
nonisolated enum WallpaperColorProvider {
    struct Sample {
        let color: CGColor
        let palette: WallpaperPalette
    }

    static let fallbackColor = CGColor(srgbRed: 0.5, green: 0.5, blue: 0.5, alpha: 1)

    private static let decodeCache = DecodeCache()

    /// The menu bar strip is this fraction of the screen's height.
    private static let menuBarStripFraction: CGFloat = 0.06

    /// Averages the wallpaper band behind the menu bar.
    static func sample(for screen: NSScreen) async -> Sample {
        guard let url = NSWorkspace.shared.desktopImageURL(for: screen), url.isFileURL else {
            return fallbackSample()
        }
        return await sample(url: url)
    }

    /// Samples a decoded wallpaper file. Takes a URL so tests can supply a fixture.
    static func sample(url: URL) async -> Sample {
        guard url.isFileURL else { return fallbackSample() }
        guard let image = await decodedImage(for: url) else { return fallbackSample() }
        let bandHeight = max(1, Int(CGFloat(image.height) * menuBarStripFraction))
        let rect = CGRect(x: 0, y: 0, width: image.width, height: bandHeight)
        return sample(image: image, band: rect)
    }

    /// Samples a vertical band at the given fraction of the picture's width,
    /// preserving the panel's position across the screen.
    static func sample(for screen: NSScreen, widthFraction: CGFloat) async -> Sample {
        guard let url = NSWorkspace.shared.desktopImageURL(for: screen), url.isFileURL else {
            return fallbackSample()
        }
        return await sample(url: url, widthFraction: widthFraction)
    }

    /// Samples a vertical band at the given fraction of the picture's width.
    /// Takes a URL so tests can supply a fixture.
    static func sample(url: URL, widthFraction: CGFloat) async -> Sample {
        guard url.isFileURL else { return fallbackSample() }
        guard let image = await decodedImage(for: url) else { return fallbackSample() }
        let bandHeight = max(1, Int(CGFloat(image.height) * menuBarStripFraction))
        let bandWidth = max(1, Int(CGFloat(image.width) * 0.15))
        let x = Int((CGFloat(image.width) - CGFloat(bandWidth)) * widthFraction.clamped(to: 0 ... 1))
        let rect = CGRect(x: x, y: 0, width: bandWidth, height: bandHeight)
        return sample(image: image, band: rect)
    }

    private static func sample(image: CGImage, band: CGRect) -> Sample {
        guard let crop = image.cropping(to: band) else {
            return Sample(color: fallbackColor, palette: image.dominantColors())
        }
        return Sample(
            color: crop.averageColor(using: nil, option: .ignoreAlpha) ?? fallbackColor,
            palette: image.dominantColors()
        )
    }

    private static func fallbackSample() -> Sample {
        Sample(color: fallbackColor, palette: WallpaperPalette(swatches: []))
    }

    private static func decodedImage(for url: URL) async -> CGImage? {
        if let cached = decodeCache.image(for: url) { return cached }
        return await Task.detached(priority: .utility) {
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
            if let image { decodeCache.store(image, for: url) }
            return image
        }.value
    }

    private final class DecodeCache: @unchecked Sendable {
        private let storage = OSAllocatedUnfairLock<[URL: CGImage]>(initialState: [:])

        func image(for url: URL) -> CGImage? {
            storage.withLock { $0[url] }
        }

        func store(_ image: CGImage, for url: URL) {
            storage.withLock { $0[url] = image }
        }
    }
}
