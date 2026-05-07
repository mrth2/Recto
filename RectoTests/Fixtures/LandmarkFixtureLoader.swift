import Foundation
@testable import Recto

struct LandmarkFixture: Decodable {
    let frames: [DecodedLandmarkSet]
}

struct DecodedLandmarkSet: Decodable {
    let timestamp: Double
    let frameConfidence: Double
    let points: [LandmarkID: FixturePoint]

    private enum CodingKeys: String, CodingKey {
        case timestamp
        case frameConfidence
        case points
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        timestamp = try container.decode(Double.self, forKey: .timestamp)
        frameConfidence = try container.decode(Double.self, forKey: .frameConfidence)
        let rawPoints = try container.decode([String: FixturePoint].self, forKey: .points)
        points = try rawPoints.reduce(into: [LandmarkID: FixturePoint]()) { partial, entry in
            guard let id = LandmarkID(rawValue: entry.key) else {
                throw DecodingError.dataCorruptedError(forKey: .points, in: container, debugDescription: "Unknown landmark id \(entry.key)")
            }
            partial[id] = entry.value
        }
    }
}

struct FixturePoint: Decodable {
    let x: Double
    let y: Double
    let confidence: Double
}

enum LandmarkFixtureLoader {
    static func load(named name: String, file: StaticString = #filePath) throws -> LandmarkFixture {
        let testsDirectory = URL(fileURLWithPath: "\(file)").deletingLastPathComponent().deletingLastPathComponent()
        let url = testsDirectory.appendingPathComponent("Fixtures/landmark_fixtures.json")
        let data = try Data(contentsOf: url)
        let fixtures = try JSONDecoder().decode([String: LandmarkFixture].self, from: data)
        guard let fixture = fixtures[name] else {
            throw NSError(domain: "LandmarkFixtureLoader", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing fixture \(name)"])
        }
        return fixture
    }
}
