import SwiftUI
import UIKit

/// Loads exercise artwork: bundled files, and pictures of library exercises from their public source, which stay on the phone.
/// Decoded thumbnails are kept in memory.
@MainActor
enum ExerciseImages {
    private static let cache = NSCache<NSString, UIImage>()

    private static let session = {
        let configuration = URLSessionConfiguration.default
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.urlCache = URLCache(memoryCapacity: 4_000_000, diskCapacity: 100_000_000, directory: URL.cachesDirectory.appending(path: "ExercisePictures"))
        configuration.httpShouldSetCookies = false
        return URLSession(configuration: configuration)
    }()

    static func image(named name: String) async -> UIImage? {
        if let file = url(for: name) { return UIImage(contentsOfFile: file.path) }
        guard let source = URL(string: name), source.scheme == "https", source.host() == "raw.githubusercontent.com",
              let (data, response) = try? await session.data(from: source), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return UIImage(data: data)
    }

    static func cachedThumbnail(_ name: String) -> UIImage? { cache.object(forKey: name as NSString) }

    static func thumbnail(_ name: String, side: CGFloat) async -> UIImage? {
        if let cached = cachedThumbnail(name) { return cached }
        guard let image = await image(named: name) else { return nil }
        let scale = side / max(1, min(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        guard let thumbnail = await image.byPreparingThumbnail(ofSize: size) else { return nil }
        cache.setObject(thumbnail, forKey: name as NSString)
        return thumbnail
    }

    /// Names come from bundled data, but a path separator must never reach the file system.
    private static func url(for name: String) -> URL? {
        guard !name.contains("/") else { return nil }
        let path = name as NSString
        return Bundle.main.url(forResource: path.deletingPathExtension, withExtension: path.pathExtension)
    }
}

/// Small decorative exercise picture for lists.
struct ExerciseThumbnail: View {
    let name: String?
    var side: CGFloat = 48
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image = image ?? name.flatMap(ExerciseImages.cachedThumbnail) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "dumbbell").foregroundStyle(Color.secondaryText)
            }
        }
        .frame(width: side, height: side)
        .background(Color.imageBackground)
        .clipShape(RoundedRectangle(cornerRadius: side / 4, style: .continuous))
        .accessibilityHidden(true)
        .task(id: name) { if let name { image = await ExerciseImages.thumbnail(name, side: side * 3) } }
    }
}

/// Alternates between the start and end position of an exercise. Starts paused when Reduce Motion is on.
struct ExerciseTechniqueImage: View {
    let title: String
    let names: [String]
    let playLabel: String
    let pauseLabel: String
    @State private var frames: [UIImage] = []
    @State private var index = 0
    @State private var playing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                // Keeps the place while a picture loads, or when there is no connection.
                if frames.isEmpty { Image(systemName: "dumbbell").font(.largeTitle).foregroundStyle(Color.secondaryText).frame(maxWidth: .infinity, minHeight: 220) }
                ForEach(frames.indices, id: \.self) { frame in
                    Image(uiImage: frames[frame]).resizable().scaledToFit().opacity(frame == index ? 1 : 0)
                }
            }
            .accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityAddTraits(.isImage)
            if frames.count > 1 {
                Button(playing ? pauseLabel : playLabel, systemImage: playing ? "pause.fill" : "play.fill") { playing.toggle() }
                    .labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44).buttonStyle(.glass)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .motion(.easeInOut(duration: 0.35), value: index)
        .task {
            guard frames.isEmpty else { return }
            var loaded: [UIImage] = []
            for name in names { if let image = await ExerciseImages.image(named: name) { loaded.append(image) } }
            guard !Task.isCancelled else { return }
            frames = loaded
            playing = frames.count > 1 && !reduceMotion
        }
        .task(id: playing) {
            while playing, !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1.3)) } catch { return }
                index = (index + 1) % frames.count
            }
        }
    }
}
