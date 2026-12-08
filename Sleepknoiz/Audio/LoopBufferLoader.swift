import AVFoundation
import SleepknoizCore

enum AudioEngineError: Error, Equatable {
    case fileNotFound(String)
    case unreadableFile(String)
}

/// Decodes a sound file into memory and makes it loop without a click.
enum LoopBufferLoader {
    /// Runs off the main actor: decoding a minute of audio takes a moment.
    @concurrent
    static func load(url: URL) async throws -> sending AVAudioPCMBuffer {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        let capacity = AVAudioFrameCount(file.length)
        guard capacity > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity),
              let chunk = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 16_384),
              let destination = buffer.floatChannelData,
              let source = chunk.floatChannelData
        else { throw AudioEngineError.unreadableFile(url.lastPathComponent) }

        // One read(into:) call can return fewer frames than asked, so read until the end.
        var filled = 0
        while filled < Int(capacity) {
            try file.read(into: chunk, frameCount: min(chunk.frameCapacity, capacity - AVAudioFrameCount(filled)))
            let count = Int(chunk.frameLength)
            if count == 0 { break }
            for channel in 0..<Int(format.channelCount) {
                (destination[channel] + filled).update(from: source[channel], count: count)
            }
            filled += count
        }
        guard filled > 0 else { throw AudioEngineError.unreadableFile(url.lastPathComponent) }
        buffer.frameLength = AVAudioFrameCount(filled)

        if let data = buffer.floatChannelData {
            let channels = (0..<Int(format.channelCount)).map { data[$0] }
            let frames = Int(buffer.frameLength)
            let fade = LoopCrossfader.fadeFrames(totalFrames: frames, sampleRate: format.sampleRate)
            let newLength = LoopCrossfader.apply(channels: channels, frameCount: frames, fadeFrames: fade)
            buffer.frameLength = AVAudioFrameCount(newLength)
        }
        return buffer
    }
}
