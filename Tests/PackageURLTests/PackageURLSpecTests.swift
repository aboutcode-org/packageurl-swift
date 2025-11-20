import XCTest
import PackageURL

final class PurlTests: XCTestCase {

    static var parseTests: [PurlTestCase] = []
    static var buildTests: [PurlTestCase] = []
    static var flattenedCases: [(String, PurlTestCase)] = []

    override class func setUp() {
        super.setUp()

        let root = URL(fileURLWithPath: #file)
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        // specification-test.json
        let mainSpec = root
            .appendingPathComponent("../purl-spec/tests/spec/specification-test.json")

        let allTests = TestLoader.loadSpecFile(url: mainSpec)

        parseTests = allTests.filter { $0.test_type == "parse" }
        buildTests = allTests.filter { $0.test_type == "build" }

        // load typed tests
        let specDir = root
            .appendingPathComponent("../purl-spec/tests/types")

        flattenedCases = TestLoader
            .loadSpecDirectory(url: specDir)

        print("Loaded \(parseTests.count) parse tests, \(buildTests.count) build tests, and \(flattenedCases.count) typed tests.")
    }

    func testParse() {
    for caseObj in Self.parseTests {
        print(caseObj.description, caseObj.input.value)
        if caseObj.expected_failure == true {
            XCTAssertThrowsError(try PackageURL(caseObj.input.value as! String))
        } else {
            if let inputStr = caseObj.input.value as? String,
               let result = try? PackageURL(inputStr) {
                XCTAssertEqual(result.canonicalized.description, caseObj.expected_output?.value as? String)
            } else {
                XCTFail("Failed to parse input string")
            }
        }
    }
}

// ---------- build tests ----------
func testBuild() {
    for tc in Self.buildTests {
        print(tc.description, tc.input.value)
        guard let dict = tc.input.value as? [String: Any] else {
            XCTFail("Invalid input dict")
            continue
        }

        let p = PackageURL(
            type: dict["type"] as? String ?? "",
            namespace: dict["namespace"] as? String,
            name: dict["name"] as? String ?? "",
            version: dict["version"] as? String,
            qualifiers: dict["qualifiers"] as? [String: String],
            subpath: dict["subpath"] as? String
        )

        if tc.expected_failure == true {
            XCTAssertThrowsError(_ = p.canonicalized.description)
        } else {
            XCTAssertEqual(p.canonicalized.description, tc.expected_output?.value as? String)
        }
    }
}

func testFlattenedCases() {
    for (filename, tc) in Self.flattenedCases {
        print(tc.description, tc.input.value)
        if tc.expected_failure == true {
            XCTAssertThrowsError( try runTestCase(tc), "Expected failure in \(filename)" )
        } else {
            XCTAssertNoThrow( try runTestCase(tc), "Unexpected failure in \(filename)" )
        }
    }
}

// ---------- runTestCase ----------
private func runTestCase(_ tc: PurlTestCase) throws {
    switch tc.test_type {

    case "parse":
        guard let inputStr = tc.input.value as? String,
              let purl = try? PackageURL(inputStr)?.canonicalized else {
            XCTFail("PackageURL returned nil")
            return
        }

        if let expected = tc.expected_output?.value as? [String: Any] {
            XCTAssertEqual(purl.type, expected["type"] as? String)
            XCTAssertEqual(purl.namespace, expected["namespace"] as? String)
            XCTAssertEqual(purl.name, expected["name"] as? String)
            XCTAssertEqual(purl.version, expected["version"] as? String)

            if let q = expected["qualifiers"] as? [String: String], !q.isEmpty {
                XCTAssertEqual(purl.qualifiers ?? [:], q)
            } else {
                XCTAssertTrue(purl.qualifiers == nil || purl.qualifiers!.isEmpty)
            }

            XCTAssertEqual(purl.subpath, expected["subpath"] as? String)
        } else {
            XCTFail("Expected output is invalid")
        }
    
    case "roundtrip":
        let inputStr = tc.input.value as! String
        guard let purl = try PackageURL(inputStr) else {
            XCTFail("PackageURL returned nil")
            return
        }
        XCTAssertEqual(purl.canonicalized.description, tc.expected_output?.value as? String)

    case "build":
        guard let dict = tc.input.value as? [String: Any] else {
            XCTFail("Invalid input dict")
            return
        }

        let purl = PackageURL(
            type: dict["type"] as? String ?? "",
            namespace: dict["namespace"] as? String,
            name: dict["name"] as? String ?? "",
            version: dict["version"] as? String,
            qualifiers: dict["qualifiers"] as? [String : String],
            subpath: dict["subpath"] as? String
        )
        XCTAssertEqual(purl.canonicalized.description, tc.expected_output?.value as? String)

    default:
        XCTFail("Unknown test type: \(tc.test_type)")
    }
}
}
