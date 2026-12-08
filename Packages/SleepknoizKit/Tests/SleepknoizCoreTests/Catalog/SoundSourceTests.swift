import Foundation
import Testing
@testable import SleepknoizCore

struct SoundSourceTests {
    private func decode(_ json: String) throws -> SoundSource {
        try JSONDecoder().decode(SoundSource.self, from: Data(json.utf8))
    }

    @Test func decodesGeneratedNoise() throws {
        #expect(try decode(#"{ "generated": "pink" }"#) == .generated(.pink))
    }

    @Test func decodesFile() throws {
        #expect(try decode(#"{ "file": "rain.m4a" }"#) == .file("rain.m4a"))
    }

    @Test func rejectsUnknownOrEmptySources() {
        #expect(throws: DecodingError.self) { try decode(#"{ "generated": "purple" }"#) }
        #expect(throws: DecodingError.self) { try decode(#"{ "file": "" }"#) }
        #expect(throws: DecodingError.self) { try decode(#"{}"#) }
    }

    @Test(arguments: [SoundSource.generated(.brown), .file("ocean.m4a")])
    func roundTrips(source: SoundSource) throws {
        let data = try JSONEncoder().encode(source)
        #expect(try JSONDecoder().decode(SoundSource.self, from: data) == source)
    }
}
