import SwiftUI
import PhotosUI
import MapKit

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
                difficulty: trail.averageDifficulty.map { Int($0.rounded()) } ?? 1,
                flowiness: 1,
                roughness: 1,
                speedyness: 1,
                has_jumps: trail.hasJumps ?? false,
                crowdiness: 1,
                review: "",
                title: trail.name,
                description: trail.description,
                selectedImages: [],
                loadedImages: []
            )
        }
        self._reviews = State(initialValue: initialReviews)
    }

    private func populateInitialReviews() {
        guard reviews.isEmpty else { return }
        print("trail", trails)
        
        var initialReviews: [UUID: TrailReviewDraft] = [:]
        for trail in trails {
            initialReviews[trail.id] = TrailReviewDraft(
                trail: trail,
                rating: 0,
                difficulty: trail.averageDifficulty.map { Int($0.rounded()) } ?? 1,
                flowiness: 1,
                roughness: 1,
                speedyness: 1,
                has_jumps: trail.hasJumps ?? false,
                crowdiness: 1,
                review: "",
                title: trail.name,
                description: trail.description,
                selectedImages: [],
                loadedImages: []
            )
        }
        self.reviews = initialReviews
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
                        if let draft = reviews[trail.id] {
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
                                Text("Submit Review")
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
            .onAppear {
                populateInitialReviews()
            }
        }
    }
    
    private func submitReviews() {
        isSubmitting = true
        
        Task {
            do {
                for (trailId, draft) in reviews {
                    // Only submit if they provided a rating
                    guard draft.rating > 0 else { continue }
                        print("\n\n SUBMITTING REVIEW")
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
                            difficulty: draft.difficulty,
                            flowiness: draft.flowiness,
                            roughness: draft.roughness,
                            speedyness: draft.speedyness,
                            crowdiness: draft.crowdiness,
                            hasJumps: draft.has_jumps,
                            title: draft.title != draft.trail.name ? draft.title : nil,
                            description: draft.description != (draft.trail.description ?? "") ? draft.description : nil,
                            review: draft.review.isEmpty ? nil : draft.review,
                            imageUris: imageUris
                        )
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
    var difficulty: Int
    var flowiness: Int
    var roughness :Int
    var speedyness :Int
    var has_jumps :Bool
    var crowdiness :Int
    var review :String
    var title: String
    var description: String
    var selectedImages: [PhotosPickerItem]
    var loadedImages: [UIImage]
}

struct TrailReviewCard: View {
    @Binding var draft: TrailReviewDraft
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if !draft.trail.locationCoordinates.isEmpty {
                TrailMapView(trail: draft.trail)
                    .frame(height: 160)
                    .cornerRadius(Spacing.radiusSmall)
                    .clipped()
            }

            Text(draft.trail.name)
                .font(.headline)
            
            // Rating
            HStack() {
                Text("Overall rating:")
                Slider(
                    value: Binding(
                        get: { Double(draft.rating) },
                        set: { draft.rating = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                Text("\(draft.rating)")
            }
            
            // Difficulty Tracker
            HStack {
                Text("Difficulty:")
                Spacer()
                Slider(
                    value: Binding(
                        get: { Double(draft.difficulty) },
                        set: { draft.difficulty = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                Text("\(draft.difficulty)")
                
            }
            
            // Difficulty Tracker
            HStack {
                Text("Flowiness:")
                Spacer()
                Slider(
                    value: Binding(
                        get: { Double(draft.flowiness) },
                        set: { draft.flowiness = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                Text("\(draft.flowiness)")
                
            }
            
            // Difficulty Tracker
            HStack {
                Text("Roughness:")
                Spacer()
                Slider(
                    value: Binding(
                        get: { Double(draft.roughness) },
                        set: { draft.roughness = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                Text("\(draft.roughness)")
                
            }
            
            // Difficulty Tracker
            HStack {
                Text("Speedyness:")
                Spacer()
                Slider(
                    value: Binding(
                        get: { Double(draft.speedyness) },
                        set: { draft.speedyness = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                Text("\(draft.speedyness)")
                
            }
            
            // Difficulty Tracker
            HStack {
                Text("Crowdiness:")
                Spacer()
                Slider(
                    value: Binding(
                        get: { Double(draft.crowdiness) },
                        set: { draft.crowdiness = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                Text("\(draft.crowdiness)")
                
            }
            
            // Difficulty Tracker
            HStack {
                Text("Jumps?")
                if (draft.has_jumps) {
                    Text("Hell Yeah 🦅")
                } else {
                    Text("Nah 🫣")
                }
                Spacer()
                Toggle("", isOn: $draft.has_jumps)
                        .labelsHidden()
                
            }
            
            VStack{
                Text("Any comments?")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("", text: $draft.review)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .lineLimit(2...4)
            }
            
            // Name/Desc Edit
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(
                    draft.title.isEmpty
                        ? "Give the trail a name"
                        : "Is this the correct name?"
                )
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Name", text: $draft.title)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Text(
                  draft.description.isEmpty
                      ? "Make a public description of the trail"
                      : "Change the description if you dont agree",
                )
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
