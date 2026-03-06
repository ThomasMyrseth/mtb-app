import SwiftUI
import PhotosUI

struct PostRideTrailReviewView: View {
    let trails: [Trail]
    @Environment(\.dismiss) private var dismiss
    
    // We maintain a state for each trail we want to review
    @State private var reviews: [UUID: TrailReviewDraft] = [:]
    @State private var isSubmitting = false
    
    var onComplete: () -> Void
    
    // Initialize view state
    init(trails: [Trail], onComplete: @escaping () -> Void) {
        self.trails = trails
        self.onComplete = onComplete
        
        var initialReviews: [UUID: TrailReviewDraft] = [:]
        for trail in trails {
            initialReviews[trail.id] = TrailReviewDraft(
                trail: trail,
                rating: 0,
                difficulty: trail.difficulty,
                title: trail.name,
                description: trail.description,
                selectedImages: [],
                loadedImages: []
            )
        }
        self._reviews = State(initialValue: initialReviews)
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    Text("How were the trails?")
                        .font(.title2)
                        .fontWeight(.bold)
                        .padding(.top, Spacing.md)
                    
                    Text("Review the trails you just rode to help others.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    ForEach(trails) { trail in
                        if var draft = reviews[trail.id] {
                            TrailReviewCard(draft: Binding(
                                get: { draft },
                                set: { reviews[trail.id] = $0 }
                            ))
                            .padding(.horizontal)
                        }
                    }
                    
                    Button(action: submitReviews) {
                        HStack {
                            if isSubmitting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            } else {
                                Text("Submit Reviews")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(Spacing.lg)
                        .background(AppColors.accentPrimary)
                        .foregroundColor(.white)
                        .cornerRadius(Spacing.radiusMedium)
                        .padding(.horizontal)
                    }
                    .disabled(isSubmitting)
                    
                    Button("Skip") {
                        dismiss()
                        onComplete()
                    }
                    .foregroundColor(.secondary)
                    .padding(.bottom, Spacing.lg)
                }
            }
            .navigationTitle("Trail Review")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
        }
    }
    
    private func submitReviews() {
        isSubmitting = true
        
        Task {
            do {
                for (trailId, draft) in reviews {
                    // Only submit if they changed something or added rating/images
                    let hasChanges = draft.rating > 0 
                                  || draft.difficulty != draft.trail.difficulty
                                  || draft.title != draft.trail.name
                                  || draft.description != draft.trail.description
                                  || !draft.loadedImages.isEmpty
                                  
                    if hasChanges {
                        var imageUris: [String] = []
                        for image in draft.loadedImages {
                            if let jpegData = image.jpegData(compressionQuality: 0.8) {
                                let tempURL = FileManager.default.temporaryDirectory
                                    .appendingPathComponent(UUID().uuidString)
                                    .appendingPathExtension("jpg")
                                try jpegData.write(to: tempURL)
                                imageUris.append(tempURL.path)
                            }
                        }
                        
                        try await APIService.shared.submitTrailReview(
                            trailId: trailId.uuidString,
                            rating: draft.rating > 0 ? draft.rating : nil,
                            difficulty: draft.difficulty != draft.trail.difficulty ? draft.difficulty : nil,
                            title: draft.title != draft.trail.name ? draft.title : nil,
                            description: draft.description != draft.trail.description ? draft.description : nil,
                            imageUris: imageUris
                        )
                    }
                }
                
                await MainActor.run {
                    isSubmitting = false
                    dismiss()
                    onComplete()
                }
            } catch {
                print("❌ Error submitting reviews: \(error)")
                await MainActor.run {
                    isSubmitting = false
                    // Still dismiss on error for now, maybe show alert later
                    dismiss()
                    onComplete()
                }
            }
        }
    }
}

// Model to hold state for each trail being reviewed
struct TrailReviewDraft {
    let trail: Trail
    var rating: Int
    var difficulty: String
    var title: String
    var description: String
    var selectedImages: [PhotosPickerItem]
    var loadedImages: [UIImage]
}

struct TrailReviewCard: View {
    @Binding var draft: TrailReviewDraft
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(draft.trail.name)
                .font(.headline)
            
            // Rating
            HStack {
                Text("Rating:")
                Spacer()
                HStack(spacing: 4) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= draft.rating ? "star.fill" : "star")
                            .foregroundColor(star <= draft.rating ? .yellow : .gray)
                            .onTapGesture {
                                draft.rating = star
                            }
                    }
                }
            }
            
            // Difficulty Tracker
            HStack {
                Text("Difficulty:")
                Spacer()
                Picker("Difficulty", selection: $draft.difficulty) {
                    ForEach(TrailDifficulty.allCases.filter { $0 != .unknown }, id: \.self) { diff in
                        Text(diff.displayName).tag(diff.rawValue)
                    }
                }
                .pickerStyle(MenuPickerStyle())
            }
            
            // Name/Desc Edit
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Trail Name")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Name", text: $draft.title)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Text("Trail Description")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Description", text: $draft.description, axis: .vertical)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .lineLimit(2...4)
            }
            
            // Images
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Add Photos")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                PhotosPicker(
                    selection: $draft.selectedImages,
                    maxSelectionCount: 5,
                    matching: .images
                ) {
                    Label("Upload Photos", systemImage: "photo.on.rectangle")
                        .padding(Spacing.sm)
                        .background(Color(.systemGray5))
                        .cornerRadius(Spacing.radiusSmall)
                }
                .onChange(of: draft.selectedImages) { _, newItems in
                    loadImages(from: newItems)
                }
                
                if !draft.loadedImages.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(Array(draft.loadedImages.enumerated()), id: \.offset) { index, image in
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 60, height: 60)
                                    .clipped()
                                    .cornerRadius(Spacing.radiusSmall)
                                    .overlay(
                                        Button(action: { draft.loadedImages.remove(at: index); draft.selectedImages.remove(at: index) }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.white)
                                                .background(Color.black.opacity(0.6))
                                                .clipShape(Circle())
                                        }
                                        .padding(4),
                                        alignment: .topTrailing
                                    )
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(Spacing.radiusMedium)
    }
    
    private func loadImages(from items: [PhotosPickerItem]) {
        Task {
            var images: [UIImage] = []
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    images.append(image)
                }
            }
            await MainActor.run {
                draft.loadedImages = images
            }
        }
    }
}
