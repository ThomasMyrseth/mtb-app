import SwiftUI
import PhotosUI
import AVFoundation

// Multi-select image + video picker used in EndRideView
struct ImagePickerView: View {
    @Binding var images: [UIImage]
    @Binding var videoURLs: [URL]
    var maxCount: Int = 10
    @State private var showPicker = false
    private var totalCount: Int { images.count + videoURLs.count }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(images.indices, id: \.self) { i in
                    thumbnailCell(onRemove: { images.remove(at: i) }) {
                        Image(uiImage: images[i])
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    }
                }
                ForEach(videoURLs.indices, id: \.self) { i in
                    thumbnailCell(onRemove: { videoURLs.remove(at: i) }) {
                        VideoThumbnailView(url: videoURLs[i])
                    }
                }
                if totalCount < maxCount {
                    Button { showPicker = true } label: {
                        VStack(spacing: Spacing.xs) {
                            Image(systemName: "plus")
                                .font(.title2)
                            Text("Add")
                                .font(.caption)
                        }
                        .frame(width: 80, height: 80)
                        .background(Color(.tertiarySystemBackground))
                        .cornerRadius(Spacing.radiusSmall)
                        .foregroundColor(AppColors.accentPrimary)
                    }
                }
            }
        }
        .sheet(isPresented: $showPicker) {
            PHPickerWrapper(images: $images, videoURLs: $videoURLs, selectionLimit: maxCount - totalCount)
        }
    }

    @ViewBuilder
    private func thumbnailCell<Content: View>(
        onRemove: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ZStack(alignment: .topTrailing) {
            content()
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: Spacing.radiusSmall))
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.white)
                    .shadow(radius: 1)
            }
            .offset(x: 4, y: -4)
        }
    }
}

struct PHPickerWrapper: UIViewControllerRepresentable {
    @Binding var images: [UIImage]
    @Binding var videoURLs: [URL]
    var selectionLimit: Int
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .any(of: [.images, .videos])
        config.selectionLimit = selectionLimit
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PHPickerWrapper

        init(_ parent: PHPickerWrapper) { self.parent = parent }

        static func compressVideo(at sourceURL: URL) async -> URL? {
            let outputURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + ".mp4")
            let asset = AVURLAsset(url: sourceURL)
            guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetMediumQuality) else { return nil }
            session.shouldOptimizeForNetworkUse = true
            do {
                try await session.export(to: outputURL, as: .mp4)
                return outputURL
            } catch {
                return nil
            }
        }

        static func compressImage(_ image: UIImage, maxDimension: CGFloat = 1920) -> UIImage {
            let size = image.size
            let scale = min(maxDimension / size.width, maxDimension / size.height, 1)
            let targetSize = CGSize(width: size.width * scale, height: size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: targetSize)
            let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: targetSize)) }
            guard let data = resized.jpegData(compressionQuality: 0.8),
                  let compressed = UIImage(data: data) else { return resized }
            return compressed
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking pickerResults: [PHPickerResult]) {
            parent.dismiss()
            guard !pickerResults.isEmpty else { return }

            Task {
                // Load and compress all images concurrently, then batch-append
                let newImages: [UIImage] = await withTaskGroup(of: UIImage?.self) { group in
                    for result in pickerResults
                        where !result.itemProvider.hasItemConformingToTypeIdentifier("public.movie")
                        && result.itemProvider.canLoadObject(ofClass: UIImage.self)
                    {
                        group.addTask {
                            let raw = await withCheckedContinuation { (cont: CheckedContinuation<UIImage?, Never>) in
                                result.itemProvider.loadObject(ofClass: UIImage.self) { obj, _ in
                                    cont.resume(returning: obj as? UIImage)
                                }
                            }
                            guard let raw else { return nil }
                            return Self.compressImage(raw)
                        }
                    }
                    var collected: [UIImage] = []
                    for await img in group { if let img { collected.append(img) } }
                    return collected
                }

                if !newImages.isEmpty {
                    await MainActor.run { self.parent.images.append(contentsOf: newImages) }
                }

                // Load and compress all videos concurrently
                await withTaskGroup(of: Void.self) { group in
                    for result in pickerResults
                        where result.itemProvider.hasItemConformingToTypeIdentifier("public.movie")
                    {
                        group.addTask {
                            let staging: URL? = await withCheckedContinuation { cont in
                                result.itemProvider.loadFileRepresentation(forTypeIdentifier: "public.movie") { url, _ in
                                    guard let url else { cont.resume(returning: nil); return }
                                    let dest = FileManager.default.temporaryDirectory
                                        .appendingPathComponent(UUID().uuidString + ".mov")
                                    do {
                                        try FileManager.default.copyItem(at: url, to: dest)
                                        cont.resume(returning: dest)
                                    } catch {
                                        cont.resume(returning: nil)
                                    }
                                }
                            }
                            guard let staging else { return }
                            let compressed = await Self.compressVideo(at: staging)
                            await MainActor.run { self.parent.videoURLs.append(compressed ?? staging) }
                        }
                    }
                }
            }
        }
    }
}

struct MediaPickerController: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Binding var videoURL: URL?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        picker.sourceType = .photoLibrary
        picker.mediaTypes = ["public.image", "public.movie"]
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: MediaPickerController

        init(_ parent: MediaPickerController) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.image = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.image = originalImage
            } else if let mediaURL = info[.mediaURL] as? URL {
                // Copy immediately — the source temp file may be cleaned up after dismiss
                let destURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString + ".mov")
                try? FileManager.default.copyItem(at: mediaURL, to: destURL)
                parent.videoURL = destURL
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct MediaThumbnailView: View {
    let uri: String

    private var url: URL? {
        uri.hasPrefix("file://") ? URL(string: uri) : URL(fileURLWithPath: uri)
    }

    private var isVideo: Bool {
        let lower = uri.lowercased()
        return lower.hasSuffix(".mov") || lower.hasSuffix(".mp4") || lower.hasSuffix(".m4v")
    }

    var body: some View {
        if let url {
            if isVideo {
                VideoThumbnailView(url: url)
            } else {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    ProgressView()
                }
            }
        }
    }
}

struct VideoThumbnailView: View {
    let url: URL
    @State private var thumbnail: UIImage?

    var body: some View {
        ZStack {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Color(.systemGray5)
            }
            Image(systemName: "play.circle.fill")
                .font(.title2)
                .foregroundColor(.white)
                .shadow(radius: 2)
        }
        .onAppear {
            Task {
                let asset = AVURLAsset(url: url)
                let generator = AVAssetImageGenerator(asset: asset)
                generator.appliesPreferredTrackTransform = true
                let time = CMTime(seconds: 0, preferredTimescale: 1)
                if let cgImage = try? await generator.image(at: time).image {
                    thumbnail = UIImage(cgImage: cgImage)
                }
            }
        }
    }
}
