import AVFoundation
import SwiftUI
import TrainingCore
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
        // The user's own pictures are written into the exercise.
        if name.hasPrefix(ExerciseLibraryService.picturePrefix) {
            return Data(base64Encoded: String(name.dropFirst(ExerciseLibraryService.picturePrefix.count))).flatMap(UIImage.init(data:))
        }
        if let file = url(for: name) { return file.pathExtension == "mp4" ? await still(of: file) : UIImage(contentsOfFile: file.path) }
        guard let source = URL(string: name), source.scheme == "https", source.host() == "raw.githubusercontent.com",
              let (data, response) = try? await session.data(from: source), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        guard let image = UIImage(data: data) else { return nil }
        return crop(in: source).flatMap { image.cgImage?.cropping(to: $0) }.map { UIImage(cgImage: $0) } ?? image
    }

    /// A moment of a clip in the middle of the movement, which tells similar exercises apart better than the start.
    private static func still(of clip: URL) async -> UIImage? {
        let asset = AVURLAsset(url: clip)
        guard let duration = try? await asset.load(.duration) else { return nil }
        // A quick movement, such as one turn of the pedals, can be over before the usual moment comes.
        let moment = min(CMTime(value: 12, timescale: 10), CMTimeMultiplyByRatio(duration, multiplier: 1, divisor: 2))
        let generator = AVAssetImageGenerator(asset: asset)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 10)
        return (try? await generator.image(at: moment).image).map { UIImage(cgImage: $0) }
    }

    /// The part of a picture that an address asks for in pixels, as in `picture.webp#xywh=10,20,300,300`.
    static func crop(in address: URL) -> CGRect? {
        guard let fragment = address.fragment(), fragment.hasPrefix("xywh=") else { return nil }
        let values = fragment.dropFirst(5).split(separator: ",", omittingEmptySubsequences: false).compactMap { Int($0) }
        guard values.count == 4, values[0] >= 0, values[1] >= 0, values[2] > 0, values[3] > 0 else { return nil }
        return CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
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
                PlaybackButton(playing: $playing, playLabel: playLabel, pauseLabel: pauseLabel)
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
