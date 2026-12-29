import Foundation
import XCTest

final class LocalizationParityTests: XCTestCase {
    private var rootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    func testLocalizableAndInfoPlistParityAcrossFourLanguages() throws {
        let langs = ["en", "de", "es", "fr"]
        let specRegex = try NSRegularExpression(pattern: #"(%(?:\d+\$)?[@dDuUxXfFeEgGcCsSp]|%lld|%ld|%llu)"#)

        for fileName in ["Localizable.strings", "InfoPlist.strings"] {
            var tables: [String: [String: String]] = [:]
            for lang in langs {
                let url = rootURL.appendingPathComponent("LeaseSnapApp/Resources/\(lang).lproj/\(fileName)")
                let data = try Data(contentsOf: url)
                let dict = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: String]
                XCTAssertNotNil(dict, "Failed to parse \(lang)/\(fileName)")
                tables[lang] = dict ?? [:]
            }
            let enKeys = Set(tables["en"]!.keys)
            for lang in langs {
                let table = tables[lang]!
                XCTAssertEqual(Set(table.keys), enKeys, "Key mismatch in \(lang)/\(fileName)")
                for (k, v) in table {
                    XCTAssertFalse(v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty value in \(lang)/\(fileName) for \(k)")
                    let enVal = tables["en"]![k]!
                    let enSpecs = specRegex.matches(in: enVal, range: NSRange(enVal.startIndex..., in: enVal)).map {
                        String(enVal[Range($0.range, in: enVal)!])
                    }.sorted()
                    let lSpecs = specRegex.matches(in: v, range: NSRange(v.startIndex..., in: v)).map {
                        String(v[Range($0.range, in: v)!])
                    }.sorted()
                    XCTAssertEqual(lSpecs, enSpecs, "Specifier mismatch in \(lang)/\(fileName) for \(k)")
                }
            }
        }
    }
}
