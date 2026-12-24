import Foundation
import Testing
@testable import TrainingLog

@MainActor
struct ExerciseImagesTests {
    private func crop(_ suffix: String) throws -> CGRect? {
        ExerciseImages.crop(in: try #require(URL(string: "https://raw.githubusercontent.com/picture.webp" + suffix)))
    }

    @Test func `crops to the part an address names`() throws {
        #expect(try crop("#xywh=97,14,306,300") == CGRect(x: 97, y: 14, width: 306, height: 300))
    }

    @Test(arguments: ["", "#start", "#xywh=", "#xywh=1,2,3", "#xywh=1,2,a,4", "#xywh=-1,2,3,4", "#xywh=1,2,0,4"])
    func `shows the whole picture otherwise`(suffix: String) throws {
        #expect(try crop(suffix) == nil)
    }
}
