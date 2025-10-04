import SwiftUI

struct RideDetailView: View {
    let ride: Ride
    @EnvironmentObject var rideService: RideService
    @Environment(\.dismiss) private var dismiss
    @State private var rideData: [RideData] = []
    @State private var isLoading = true

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Map View
                    RideMapView(rideData: rideData)
                        .frame(height: 300)
                        .cornerRadius(12)

                    // Ride Info
                    VStack(alignment: .leading, spacing: 16) {
                        Text(ride.title)
                            .font(.title)
                            .fontWeight(.bold)

                        if let description = ride.description {
                            Text(description)
                                .font(.body)
                        }

                        // Stats Grid
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            DetailStatCard(
                                title: "Distance",
                                value: ride.formattedDistance,
                                icon: "location"
                            )

                            DetailStatCard(
                                title: "Duration",
                                value: ride.formattedDuration,
                                icon: "clock"
                            )

                            DetailStatCard(
                                title: "Avg Speed",
                                value: ride.formattedAverageSpeed,
                                icon: "speedometer"
                            )

                            DetailStatCard(
                                title: "Status",
                                value: ride.status!.rawValue.capitalized,
                                icon: "info.circle"
                            )
                        }

                        // Timestamps
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Ride Details")
                                .font(.headline)

                            Label("Started: \(ride.startTime?.formatted() ?? "No start tim")", systemImage: "play.circle")
                                .font(.caption)

                            if let endTime = ride.endTime {
                                Label("Ended: \(endTime.formatted())", systemImage: "stop.circle")
                                    .font(.caption)
                            }
                        }

                        // Images
                        if !ride.images.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Photos")
                                    .font(.headline)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(ride.images, id: \.self) { imageUrl in
                                            AsyncImage(url: URL(string: imageUrl)) { image in
                                                image
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fill)
                                            } placeholder: {
                                                Rectangle()
                                                    .fill(Color.gray.opacity(0.3))
                                                    .overlay {
                                                        ProgressView()
                                                    }
                                            }
                                            .frame(width: 120, height: 120)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Ride Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadRideData()
            }
        }
    }

    private func loadRideData() async {
        do {
            rideData = try await rideService.getRideData(for: ride.id)
            isLoading = false
        } catch {
            print("❌ Failed to load ride data: \(error)")
            isLoading = false
        }
    }
}

struct DetailStatCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
    }
}

struct AllRidesView: View {
    let rides: [Ride]

    var body: some View {
        List(rides) { ride in
            NavigationLink(destination: RideDetailView(ride: ride)) {
                RideRowView(ride: ride) { }
            }
        }
        .navigationTitle("All Rides")
    }
}

#Preview {
    RideDetailView(ride: Ride.sample)
        .environmentObject(RideService.shared)
}
