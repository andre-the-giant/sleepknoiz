#!/bin/sh
# Renders the app icon (1024 × 1024, opaque) into the asset catalog.
# The drawing is `Sleepknoiz/DesignSystem/AppMark.swift`, the same view as the About logo
# and the lock-screen artwork, so they always match. Run it again after changing AppMark.
set -eu
cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
OUT="$PWD/Sleepknoiz/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

cat > "$WORK/main.swift" <<'SWIFT'
import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

@main
struct RenderIcon {
    @MainActor
    static func main() {
        _ = NSApplication.shared // SwiftUI rendering needs an app object, even off screen.
        let renderer = ImageRenderer(content: AppMark().frame(width: 1024, height: 1024))
        renderer.scale = 1
        guard let image = renderer.cgImage else { fatalError("render failed") }

        // Flatten onto an opaque RGB bitmap: App Store icons must not have an alpha channel.
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { fatalError("no context") }
        context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        guard let flat = context.makeImage() else { fatalError("no image") }

        // Refuse to write a blank icon.
        var sum = 0
        let data = CFDataGetBytePtr(flat.dataProvider!.data!)!
        for i in stride(from: 0, to: flat.bytesPerRow * 1024, by: 4 * 97) { sum += Int(data[i]) }
        guard sum > 0 else { fatalError("rendered icon is blank") }

        let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
        let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, flat, nil)
        guard CGImageDestinationFinalize(dest) else { fatalError("write failed") }
    }
}
SWIFT

xcrun swiftc -parse-as-library -O -target arm64-apple-macos14 \
  Sleepknoiz/DesignSystem/AppMark.swift "$WORK/main.swift" -o "$WORK/render"
"$WORK/render" "$OUT"
echo "Wrote $OUT"
