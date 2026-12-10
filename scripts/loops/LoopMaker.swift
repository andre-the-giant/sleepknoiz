// Cuts an app-ready loop out of a long field recording.
//
// usage: LoopMaker <in.wav> <out.wav> <preview.wav> <length s> <ambient|storm|crackle|periodic> <start s|auto> <gain dB> <stereo|mono>
//
// - ambient: picks the steadiest window (no one-off events that would repeat at every loop).
// - storm: picks a representative window and tames thunder cracks with a soft peak limiter.
// - crackle: like ambient, with a looser limiter so fire crackles stay crisp but audible.
// - periodic: sizes the loop to a whole number of cycles (clocks), so the seam stays in time.
//
// The app crossfades the last second into the first at load (LoopCrossfader, 1 s), so
// `out.wav` is the raw excerpt, one second longer than the loop heard in the app.
// `preview.wav` is the loop as the app plays it, twice in a row: the seam is in the middle.

import AVFoundation
import Foundation

let appFadeSeconds = 1.0
let targetRMSdB = -20.0
let peakCeilingdB = -1.0

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("LoopMaker: \(message)\n".utf8))
    exit(1)
}

// MARK: - IO

func read(_ path: String) -> (channels: [[Float]], rate: Double) {
    guard let file = try? AVAudioFile(forReading: URL(fileURLWithPath: path)) else { fail("cannot open \(path)") }
    let format = file.processingFormat
    let channelCount = Int(format.channelCount)
    var channels = [[Float]](repeating: [], count: channelCount)
    for index in channels.indices { channels[index].reserveCapacity(Int(file.length)) }
    guard let chunk = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 65_536) else { fail("buffer") }
    // Read until EOF: a single read can come back short.
    while true {
        do { try file.read(into: chunk) } catch { break }
        let count = Int(chunk.frameLength)
        if count == 0 { break }
        for c in 0..<channelCount {
            channels[c].append(contentsOf: UnsafeBufferPointer(start: chunk.floatChannelData![c], count: count))
        }
    }
    return (channels, format.sampleRate)
}

func write(_ path: String, _ channels: [[Float]], rate: Double) {
    let frames = channels[0].count
    guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate,
                                     channels: AVAudioChannelCount(channels.count), interleaved: false),
          let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)) else { fail("format") }
    buffer.frameLength = AVAudioFrameCount(frames)
    for (c, samples) in channels.enumerated() {
        samples.withUnsafeBufferPointer { buffer.floatChannelData![c].update(from: $0.baseAddress!, count: frames) }
    }
    let settings: [String: Any] = [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate,
        AVNumberOfChannelsKey: channels.count, AVLinearPCMBitDepthKey: 32,
        AVLinearPCMIsFloatKey: true, AVLinearPCMIsNonInterleaved: false,
    ]
    do {
        let file = try AVAudioFile(forWriting: URL(fileURLWithPath: path), settings: settings,
                                   commonFormat: .pcmFormatFloat32, interleaved: false)
        try file.write(from: buffer)
    } catch { fail("cannot write \(path): \(error)") }
}

// MARK: - Analysis

func dB(_ power: Double) -> Double { 10 * log10(max(power, 1e-12)) }

/// Mean power (all channels) per block, in dB.
func blockLevels(_ channels: [[Float]], block: Int) -> [Double] {
    let count = channels[0].count / block
    return (0..<count).map { b in
        var sum = 0.0
        for channel in channels {
            for i in (b * block)..<((b + 1) * block) { sum += Double(channel[i] * channel[i]) }
        }
        return dB(sum / Double(block * channels.count))
    }
}

func median(_ values: ArraySlice<Double>) -> Double {
    let sorted = values.sorted()
    return sorted[sorted.count / 2]
}

func stddev(_ values: ArraySlice<Double>) -> Double {
    let mean = values.reduce(0, +) / Double(values.count)
    return (values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)).squareRoot()
}

/// Start frame of the best window of `length` frames.
func chooseStart(_ channels: [[Float]], rate: Double, length: Int, mode: String) -> Int {
    let block = Int(rate / 2)
    let levels = blockLevels(channels, block: block)
    let window = max(1, length / block)
    var margin = 10 // 5 s: skip fade-ins and handling noise at the edges
    if levels.count - 2 * margin < window { margin = 0 }
    let last = levels.count - margin - window
    guard last >= margin else { return 0 }
    let fileMedian = median(levels[...])
    var best = (score: Double.infinity, start: margin)
    for start in stride(from: margin, through: last, by: 2) {
        let slice = levels[start..<(start + window)]
        let med = median(slice)
        let score: Double
        if mode == "storm" {
            // Representative of the whole storm, not its quietest or loudest stretch.
            score = abs(med - fileMedian) + 0.2 * stddev(slice)
        } else {
            // Steady: low spread and no block far above the window's median.
            score = stddev(slice) + 0.5 * (slice.max()! - med)
        }
        if score < best.score { best = (score, start) }
    }
    return best.start * block
}

/// Envelope at 1 ms resolution (mean absolute value).
func envelope(_ channels: [[Float]], hop: Int) -> [Double] {
    let count = channels[0].count / hop
    return (0..<count).map { h in
        var sum = 0.0
        for channel in channels { for i in (h * hop)..<((h + 1) * hop) { sum += Double(abs(channel[i])) } }
        return sum
    }
}

func correlation(_ x: [Double], _ a: Int, _ b: Int, _ n: Int) -> Double {
    var xy = 0.0, xx = 0.0, yy = 0.0
    for i in 0..<n { xy += x[a + i] * x[b + i]; xx += x[a + i] * x[a + i]; yy += x[b + i] * x[b + i] }
    return xy / max((xx * yy).squareRoot(), 1e-12)
}

/// Loop length in frames for a periodic sound (clocks): the lag near `wanted` where the sound
/// best repeats itself, refined to a quarter millisecond, so the tail lines up with the head
/// where the app crossfades. Works for uneven beats too, since it never assumes a cycle.
func periodicLength(_ channels: [[Float]], rate: Double, start: Int, wanted: Int, available: Int) -> Int {
    let fade = Int(rate * appFadeSeconds)
    let hop = Int(rate / 1000)
    let env = envelope(channels, hop: hop)
    let s = start / hop
    let compare = 1500 // 1.5 s of envelope
    let maxLag = (available - fade) / hop - compare - 2
    let range = max(1000, wanted / hop - 5000)...min(wanted / hop + 1000, maxLag)
    guard !range.isEmpty else { fail("periodic: file too short") }
    var coarse = (lag: range.lowerBound, r: -1.0)
    for lag in range {
        let r = correlation(env, s, s + lag, compare)
        if r > coarse.r { coarse = (lag, r) }
    }
    let fine = max(1, Int(rate / 4000))
    let fineEnv = envelope(channels, hop: fine)
    let center = coarse.lag * hop / fine
    var best = (lag: center, r: -1.0)
    for lag in (center - 8)...(center + 8) where start / fine + lag + compare * 4 < fineEnv.count {
        let r = correlation(fineEnv, start / fine, start / fine + lag, compare * 4)
        if r > best.r { best = (lag, r) }
    }
    print(String(format: "  repeat every %.3f s, seam correlation %.3f", Double(best.lag * fine) / rate, best.r))
    return best.lag * fine
}

// MARK: - Processing

/// Look-ahead peak limiter: 5 ms ramp, 300 ms release, linked channels.
func limit(_ channels: inout [[Float]], threshold: Float, rate: Double) {
    let frames = channels[0].count
    let ahead = Int(rate * 0.005)
    var peak = [Float](repeating: 0, count: frames)
    for i in 0..<frames { peak[i] = channels.map { abs($0[i]) }.max()! }
    // Sliding maximum over the look-ahead window.
    var deque: [Int] = [], head = 0
    var ahead_max = [Float](repeating: 0, count: frames)
    for j in 0..<(frames + ahead) {
        if j < frames {
            while deque.count > head && peak[deque.last!] <= peak[j] { deque.removeLast() }
            deque.append(j)
        }
        let i = j - ahead
        if i >= 0 {
            while deque[head] < i { head += 1 }
            ahead_max[i] = peak[deque[head]]
        }
    }
    // Gain that keeps every sample under the threshold (instant attack, smooth release)…
    let release = Float(1 - exp(-1 / (rate * 0.3)))
    var instant = [Float](repeating: 1, count: frames)
    var gain: Float = 1
    for i in 0..<frames {
        let target = ahead_max[i] > threshold ? threshold / ahead_max[i] : 1
        gain = min(target, gain + (1 - gain) * release)
        instant[i] = gain
    }
    // …then averaged over the look-ahead window, so each dip is a 5 ms ramp that is
    // complete by the time the peak arrives.
    var sum = instant[0..<min(ahead, frames)].reduce(0, +)
    for i in 0..<frames {
        let window = Float(min(ahead, frames - i))
        let g = sum / window
        for c in channels.indices { channels[c][i] *= g }
        sum -= instant[i]
        if i + ahead < frames { sum += instant[i + ahead] }
    }
}

func rms(_ channels: [[Float]]) -> Double {
    var sum = 0.0
    for channel in channels { for s in channel { sum += Double(s * s) } }
    return (sum / Double(channels[0].count * channels.count)).squareRoot()
}

func peak(_ channels: [[Float]]) -> Float { channels.map { $0.map(abs).max()! }.max()! }

/// Same equal-power crossfade as the app's LoopCrossfader.
func appLoop(_ channels: [[Float]], rate: Double) -> [[Float]] {
    let frames = channels[0].count
    let fade = min(Int(rate * appFadeSeconds), frames / 4)
    let length = frames - fade
    return channels.map { channel in
        var out = Array(channel[0..<length])
        for i in 0..<fade {
            let t = Double(i) / Double(fade)
            out[i] = channel[i] * Float(sin(.pi / 2 * t)) + channel[length + i] * Float(cos(.pi / 2 * t))
        }
        return out
    }
}

// MARK: - Main

let args = CommandLine.arguments
guard args.count == 9, let length = Double(args[4]), let gainOffset = Double(args[7]) else {
    fail("usage: LoopMaker in.wav out.wav preview.wav length ambient|storm|periodic start|auto gaindB stereo|mono")
}
let mode = args[5]
var (channels, rate) = read(args[1])
if args[8] == "mono" && channels.count > 1 {
    let n = channels[0].count
    channels = [(0..<n).map { i in channels.reduce(0) { $0 + $1[i] } / Float(channels.count) }]
}
let total = channels[0].count
var wanted = Int(length * rate)
if wanted > total { print("  file is shorter than \(length) s: using all of it"); wanted = total }
var start = args[6] == "auto" ? (mode == "periodic" ? 0 : chooseStart(channels, rate: rate, length: wanted, mode: mode)) : Int(Double(args[6])! * rate)
start = min(max(0, start), total - wanted)
var excerptLength = wanted
if mode == "periodic" {
    let loop = periodicLength(channels, rate: rate, start: start, wanted: wanted - Int(rate * appFadeSeconds),
                              available: total - start)
    excerptLength = loop + Int(rate * appFadeSeconds)
}
var excerpt = channels.map { Array($0[start..<(start + excerptLength)]) }

// Remove DC offset.
for c in excerpt.indices {
    let mean = excerpt[c].reduce(0, +) / Float(excerpt[c].count)
    for i in excerpt[c].indices { excerpt[c][i] -= mean }
}
// Peaks allowed above the average level: thunder cracks are tamed the most; fire crackles keep
// their snap; steady ambiences are barely touched. Clocks are left alone.
let crestdB: Double? = ["storm": 12, "crackle": 22, "ambient": 18][mode]
if let crestdB {
    // Limiting lowers the average too (fire energy is mostly in the crackles), so repeat
    // until the peaks really sit within the allowed crest.
    for _ in 0..<4 {
        let threshold = Float(rms(excerpt) * pow(10, crestdB / 20))
        if peak(excerpt) <= threshold * 1.12 { break }
        limit(&excerpt, threshold: threshold, rate: rate)
    }
}
var gain = targetRMSdB + gainOffset - 20 * log10(rms(excerpt))
gain = min(gain, peakCeilingdB - 20 * log10(Double(peak(excerpt))))
let linear = Float(pow(10, gain / 20))
for c in excerpt.indices { for i in excerpt[c].indices { excerpt[c][i] *= linear } }

write(args[2], excerpt, rate: rate)
let loop = appLoop(excerpt, rate: rate)
write(args[3], loop.map { $0 + $0 }, rate: rate)
print(String(format: "  start %.1f s, loop %.1f s, gain %+.1f dB, RMS %.1f dBFS, peak %.1f dBFS",
             Double(start) / rate, Double(loop[0].count) / rate, gain,
             20 * log10(rms(excerpt)), 20 * log10(Double(peak(excerpt)))))
