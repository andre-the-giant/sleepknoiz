#!/bin/sh
# Generates short placeholder loops for every recorded sound in the catalog, so the app
# can be tried before the real recordings arrive. Each placeholder roughly resembles its
# sound (drops, rumbles, chirps, ticks…). They are marked "Placeholder" in
# docs/SOUND_LICENSES.md, and a Release build refuses to ship them.
#
# Usage: scripts/make-placeholders.sh [--force]
#   --force  overwrite files that already exist (otherwise only missing files are made)
set -eu
cd "$(dirname "$0")/.."
OUT=Sleepknoiz/Resources/Sounds
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT"
FORCE=${1:-}

IDS="rain heavy-rain rain-roof rain-tent thunder rain-window forest birds-dawn river ocean wind crickets fan air-con dryer fireplace clock heartbeat shush hum"

cat > "$WORK/gen.swift" <<'SWIFT'
import Foundation

let sr = 44_100.0
let seconds = 20.0
let n = Int(sr * seconds)
var state: UInt64 = 0x9E3779B97F4A7C15
func rnd() -> Double { // xorshift64*, uniform [-1, 1)
    state ^= state >> 12; state ^= state << 25; state ^= state >> 27
    return Double((state &* 2685821657736338717) >> 11) / Double(1 << 52) - 1
}
func chance(_ p: Double) -> Bool { (rnd() + 1) / 2 < p }

struct OnePole { var a: Double; var y = 0.0
    init(hz: Double) { a = exp(-2 * .pi * hz / sr) }
    mutating func lp(_ x: Double) -> Double { y = a * y + (1 - a) * x; return y }
    mutating func hp(_ x: Double) -> Double { x - lp(x) }
}
struct Pink { var b = [Double](repeating: 0, count: 7)
    mutating func next(_ w: Double) -> Double {
        b[0] = 0.99886 * b[0] + w * 0.0555179; b[1] = 0.99332 * b[1] + w * 0.0750759
        b[2] = 0.96900 * b[2] + w * 0.1538520; b[3] = 0.86650 * b[3] + w * 0.3104856
        b[4] = 0.55000 * b[4] + w * 0.5329522; b[5] = -0.7616 * b[5] - w * 0.0168980
        let out = b[0] + b[1] + b[2] + b[3] + b[4] + b[5] + b[6] + w * 0.5362
        b[6] = w * 0.115926; return out * 0.11
    }
}
struct Brown { var y = 0.0
    mutating func next(_ w: Double) -> Double { y = (y + 0.02 * w) / 1.02; return y * 3.5 }
}
/// Short decaying events (drops, clicks, thumps) summed over time.
struct Events { var env = 0.0; var decay = 0.0; var amp = 0.0
    mutating func trigger(amp a: Double, ms: Double) { env = 1; amp = a; decay = exp(-1 / (sr * ms / 1000)) }
    mutating func next() -> Double { env *= decay; return env * amp }
}
func sine(_ hz: Double, _ i: Int) -> Double { sin(2 * .pi * hz * Double(i) / sr) }

func render(_ id: String) -> [Double] {
    var out = [Double](repeating: 0, count: n)
    var pink = Pink(), brown = Brown(), ev = Events(), ev2 = Events()
    var f1 = OnePole(hz: 800), f2 = OnePole(hz: 3000), f3 = OnePole(hz: 200)
    var chirpPhase = 0.0, chirpLeft = 0, chirpHz = 0.0
    for i in 0..<n {
        let t = Double(i) / sr
        let w = rnd()
        var s = 0.0
        switch id {
        case "rain":
            if chance(0.0009) { ev.trigger(amp: 0.25 + 0.3 * abs(rnd()), ms: 6) }
            s = pink.next(w) * 0.6 + f2.hp(rnd() * ev.next())
        case "heavy-rain":
            if chance(0.004) { ev.trigger(amp: 0.2 + 0.3 * abs(rnd()), ms: 5) }
            s = pink.next(w) * 0.9 + brown.next(rnd()) * 0.25 + f2.hp(rnd() * ev.next())
        case "rain-roof":
            if chance(0.0025) { ev.trigger(amp: 0.5 + 0.4 * abs(rnd()), ms: 12) }
            s = brown.next(w) * 0.35 + f1.lp(rnd() * ev.next()) * 2.5 + pink.next(rnd()) * 0.2
        case "rain-tent":
            if chance(0.005) { ev.trigger(amp: 0.4 + 0.4 * abs(rnd()), ms: 9) }
            s = f1.lp(f3.hp(rnd() * ev.next())) * 3 + pink.next(w) * 0.25
        case "thunder":
            let cycle = t.truncatingRemainder(dividingBy: 7)
            let rumble = cycle < 0.4 ? cycle / 0.4 : exp(-(cycle - 0.4) / 1.6)
            s = brown.next(w) * (0.25 + 1.2 * rumble) + pink.next(rnd()) * 0.15
        case "rain-window":
            if chance(0.0015) { ev.trigger(amp: 0.35, ms: 3) }
            s = f3.hp(pink.next(w)) * 0.5 + f2.hp(rnd() * ev.next())
        case "forest", "birds-dawn":
            let rate = id == "forest" ? 0.00004 : 0.00025
            if chirpLeft == 0, chance(rate) { chirpLeft = Int(sr * (0.05 + 0.08 * abs(rnd()))); chirpHz = 2200 + 2200 * abs(rnd()) }
            if chirpLeft > 0 {
                chirpLeft -= 1
                chirpHz *= 1.00002
                chirpPhase += 2 * .pi * chirpHz / sr
                s += sin(chirpPhase) * 0.25 * sin(.pi * Double(chirpLeft % 2205) / 2205)
            }
            s += f1.lp(pink.next(w)) * (id == "forest" ? 0.9 : 0.35)
        case "river":
            let flutter = 0.6 + 0.4 * f3.lp(rnd() * 8)
            s = f2.lp(f3.hp(pink.next(w))) * 1.6 * flutter + pink.next(rnd()) * 0.15
        case "ocean":
            let wave = pow(sin(.pi * t / 8), 2)
            s = (brown.next(w) * 0.5 + pink.next(rnd()) * 0.5) * (0.25 + 0.9 * wave)
        case "wind":
            let cutoff = 300 + 900 * (0.5 + 0.5 * sin(2 * .pi * t / 9))
            f1.a = exp(-2 * .pi * cutoff / sr)
            s = f1.lp(w) * 2.2 * (0.5 + 0.5 * sin(2 * .pi * t / 13 + 1))
        case "crickets":
            let cycle = t.truncatingRemainder(dividingBy: 0.7)
            let pulse = cycle < 0.18 && (cycle * 1000).truncatingRemainder(dividingBy: 60) < 22
            s = (pulse ? sine(4500, i) * 0.22 : 0) + brown.next(w) * 0.12
        case "fan":
            s = brown.next(w) * 0.6 + pink.next(rnd()) * 0.2 + sine(120, i) * 0.03
        case "air-con":
            s = f1.lp(pink.next(w)) * 1.2 + brown.next(rnd()) * 0.3 + sine(60, i) * 0.04
        case "dryer":
            if Int(t * sr) % Int(sr * 1.1) == 0 { ev.trigger(amp: 0.8, ms: 90) }
            s = brown.next(w) * 0.5 + f3.lp(rnd() * ev.next()) * 4
        case "fireplace":
            if chance(0.0012) { ev.trigger(amp: 0.3 + 0.6 * abs(rnd()), ms: 2) }
            if chance(0.0002) { ev2.trigger(amp: 0.6, ms: 25) }
            s = f1.lp(brown.next(w)) * 0.8 + f2.hp(rnd() * (ev.next() + ev2.next()))
        case "clock":
            let k = Int(t * sr) % Int(sr)
            if k == 0 { ev.trigger(amp: 0.7, ms: 4); ev2 = Events() }
            if k == Int(sr / 2) { ev2.trigger(amp: 0.5, ms: 5) }
            s = f2.hp(rnd() * ev.next()) + f1.lp(rnd() * ev2.next()) * 2 + pink.next(w) * 0.03
        case "heartbeat":
            let k = Int(t * sr) % Int(sr)
            if k == 0 { ev.trigger(amp: 1, ms: 70) }
            if k == Int(sr * 0.28) { ev.trigger(amp: 0.7, ms: 60) }
            s = sine(48, i) * ev.next() + brown.next(w) * 0.05
        case "shush":
            let cycle = t.truncatingRemainder(dividingBy: 1.6)
            let env = cycle < 1.1 ? sin(.pi * cycle / 1.1) : 0
            s = f3.hp(f2.lp(w)) * 0.8 * env
        case "hum":
            let vib = 1 + 0.003 * sin(2 * .pi * 5 * t)
            s = (sine(110 * vib, i) + sine(220 * vib, i) * 0.3 + sine(330 * vib, i) * 0.1) * 0.25 + pink.next(w) * 0.05
        default:
            s = pink.next(w)
        }
        out[i] = s
    }
    let peak = out.map(abs).max() ?? 1
    return out.map { $0 / max(peak, 1e-9) * 0.8 }
}

func writeWAV(_ samples: [Double], to path: String) {
    var data = Data()
    func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    data.append(contentsOf: Array("RIFF".utf8)); u32(UInt32(36 + samples.count * 2))
    data.append(contentsOf: Array("WAVEfmt ".utf8)); u32(16); u16(1); u16(1)
    u32(UInt32(sr)); u32(UInt32(sr) * 2); u16(2); u16(16)
    data.append(contentsOf: Array("data".utf8)); u32(UInt32(samples.count * 2))
    for s in samples { u16(UInt16(bitPattern: Int16(max(-1, min(1, s)) * 32767))) }
    FileManager.default.createFile(atPath: path, contents: data)
}

let dir = CommandLine.arguments[1]
for id in CommandLine.arguments.dropFirst(2) {
    // djb2: the same id always gives the same placeholder (hashValue is random per run).
    state = id.utf8.reduce(UInt64(5381)) { ($0 << 5) &+ $0 &+ UInt64($1) } | 1
    writeWAV(render(id), to: "\(dir)/\(id).wav")
}
SWIFT

TODO=""
for id in $IDS; do
  if [ "$FORCE" = "--force" ] || [ ! -f "$OUT/$id.m4a" ]; then TODO="$TODO $id"; fi
done
if [ -z "$TODO" ]; then echo "All placeholders already exist (use --force to remake them)."; exit 0; fi

xcrun swiftc -O -o "$WORK/gen" "$WORK/gen.swift"
# shellcheck disable=SC2086
"$WORK/gen" "$WORK" $TODO
for id in $TODO; do
  afconvert -f m4af -d aac -b 64000 "$WORK/$id.wav" "$OUT/$id.m4a"
  echo "made $OUT/$id.m4a"
done
