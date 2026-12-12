//
//  WallpaperColorProviderTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import CoreGraphics
import Foundation
import Testing
@testable import Thaw

@Suite("Wallpaper color provider")
struct WallpaperColorProviderTests {
    private func imageFile(top: CGColor, bottom: CGColor) throws -> URL {
        let width = 100
        let height = 100
        let space = CGColorSpaceCreateDeviceRGB()
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(bottom)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(top)
        context.fill(CGRect(x: 0, y: height - 10, width: width, height: 10))
        let image = try #require(context.makeImage())
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("WallpaperColorProviderTests-\(UUID().uuidString).png")
        let bitmap = NSBitmapImageRep(cgImage: image)
        try #require(bitmap.representation(using: .png, properties: [:])).write(to: url)
        return url
    }

    @Test("The menu bar sample uses the top band, not the whole picture")
    func samplesTopBand() async throws {
        let url = try imageFile(
            top: CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1),
            bottom: CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
        )
        defer { try? FileManager.default.removeItem(at: url) }

        let sample = await WallpaperColorProvider.sample(url: url)
        let red = try #require(sample.color.components)[0]
        #expect(red > 0.5, "the red top band should dominate the 6% menu bar strip")
    }

    @Test("A width fraction selects a band at the matching horizontal position")
    func samplesPositionBand() async throws {
        let context = try #require(CGContext(data: nil, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 85, y: 90, width: 15, height: 10))
        let image = try #require(context.makeImage())
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("WallpaperColorProviderTests-\(UUID().uuidString).png")
        try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let left = await WallpaperColorProvider.sample(url: url, widthFraction: 0)
        let right = await WallpaperColorProvider.sample(url: url, widthFraction: 1)
        let leftRed = try #require(left.color.components)[0]
        let rightRed = try #require(right.color.components)[0]
        #expect(rightRed > leftRed)
    }

    @Test("A non-file URL returns the fallback color and empty palette")
    func nonFileURLFallsBack() async throws {
        let url = try #require(URL(string: "https://example.com/wallpaper.png"))
        let sample = await WallpaperColorProvider.sample(url: url)
        #expect(sample.color == WallpaperColorProvider.fallbackColor)
        #expect(sample.palette.primary == nil)
    }
}
