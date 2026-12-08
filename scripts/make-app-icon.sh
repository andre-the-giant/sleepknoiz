#!/bin/sh
# Renders the provisional Ember app icon (1024 × 1024, opaque) into the asset catalog.
# Replace it with a designed icon when there is one; this keeps builds valid meanwhile.
set -eu
cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
OUT="$PWD/Sleepknoiz/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

cat > "$WORK/icon.swift" <<'SWIFT'
import AppKit
import SwiftUI

struct Icon: View {
    let amber = Color(red: 0.910, green: 0.635, blue: 0.361)
    let glow = Color(red: 0.949, green: 0.765, blue: 0.545)
    let night = Color(red: 0.055, green: 0.043, blue: 0.035)

    var body: some View {
        ZStack {
            night
            RadialGradient(colors: [Color(red: 0.32, green: 0.19, blue: 0.10), night],
                           center: UnitPoint(x: 0.36, y: 0.34), startRadius: 0, endRadius: 720)
            // Soft halo behind the moon
            Circle()
                .fill(RadialGradient(colors: [amber.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 330))
                .frame(width: 660, height: 660)
                .offset(x: -70, y: -40)
            // Crescent
            Circle()
                .fill(LinearGradient(colors: [glow, amber], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 430, height: 430)
                .mask {
                    ZStack {
                        Rectangle()
                        Circle().frame(width: 380, height: 380).offset(x: 120, y: -70).blendMode(.destinationOut)
                    }
                    .compositingGroup()
                }
                .offset(x: -80, y: -30)
                .shadow(color: amber.opacity(0.6), radius: 40)
            // Sound arcs
            ForEach(0..<3) { i in
                Circle()
                    .trim(from: 0.40, to: 0.60)
                    .stroke(amber.opacity(0.75 - Double(i) * 0.22),
                            style: StrokeStyle(lineWidth: 30, lineCap: .round))
                    .frame(width: CGFloat(300 + i * 150), height: CGFloat(300 + i * 150))
                    .rotationEffect(.degrees(180))
                    .offset(x: 120, y: 120)
            }
            // A few stars
            ForEach([(0.76, 0.22, 14.0), (0.66, 0.12, 9.0), (0.86, 0.36, 8.0), (0.22, 0.80, 7.0)], id: \.0) { x, y, size in
                Circle().fill(glow.opacity(0.9)).frame(width: size, height: size)
                    .position(x: 1024 * x, y: 1024 * y)
            }
        }
        .frame(width: 1024, height: 1024)
    }
}

@main
struct RenderIcon {
    @MainActor
    static func main() {
let renderer = ImageRenderer(content: Icon())
renderer.scale = 1
guard let cg = renderer.cgImage else { fatalError("render failed") }
// Flatten onto an opaque bitmap: App Store icons must not have an alpha channel.
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 3, hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current?.cgContext.draw(cg, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    }
}
SWIFT

xcrun swiftc -O -parse-as-library -o "$WORK/icon" "$WORK/icon.swift"
"$WORK/icon" "$OUT"
echo "wrote $OUT"
