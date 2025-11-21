import Foundation

struct SpecFile: Codable {
    let tests: [PurlTestCase]
}

public final class TestLoader {
    public static func loadSpecFile(url: URL) -> [PurlTestCase] {
        let data = try! Data(contentsOf: url)
        let decoder = JSONDecoder()
        let file = try! decoder.decode(SpecFile.self, from: data)
        return file.tests
    }

    public static func loadSpecDirectory(url: URL) -> [(String, PurlTestCase)] {
        let fm = FileManager.default
        var results: [(String, PurlTestCase)] = []

        let files = try! fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
        for file in files {
            if file.lastPathComponent.contains("-test.json") {
                let tests = loadSpecFile(url: file)
                for t in tests {
                    results.append((file.lastPathComponent, t))
                }
            }
        }
        return results
    }
}
