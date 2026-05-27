import SwiftUI

struct GearSetupView: View {
    let user: User
    let onComplete: () -> Void

    @State private var gear: [Gear] = []
    @State private var showAddSheet = false
    @State private var isCompleting = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: Spacing.xl) {
                        VStack(spacing: Spacing.sm) {
                            Image(systemName: "bicycle.circle.fill")
                                .font(.system(size: 56))
                                .foregroundColor(AppColors.accentPrimary)

                            Text("Add Your Gear")
                                .font(.title)
                                .fontWeight(.bold)

                            Text("Tell the community what you ride")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, Spacing.xl)

                        if gear.isEmpty {
                            VStack(spacing: Spacing.md) {
                                Image(systemName: "plus.square.dashed")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                Text("No gear added yet")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.xxl)
                        } else {
                            VStack(spacing: Spacing.sm) {
                                ForEach(gear) { item in
                                    HStack(spacing: Spacing.sm) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.name)
                                                .font(.subheadline)
                                                .fontWeight(.semibold)
                                            if let brand = item.brand, !brand.isEmpty {
                                                Text(brand)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                        Spacer()
                                        Text(item.typeDisplayName)
                                            .font(.system(size: 10))
                                            .fontWeight(.medium)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(AppColors.accentPrimary.opacity(0.12))
                                            .foregroundColor(AppColors.accentPrimary)
                                            .cornerRadius(4)
                                    }
                                    .padding(Spacing.sm)
                                    .background(AppColors.backgroundSecondary)
                                    .cornerRadius(Spacing.radiusMedium)
                                }
                            }
                            .padding(.horizontal, Spacing.lg)
                        }

                        Button(action: { showAddSheet = true }) {
                            Label("Add Item", systemImage: "plus")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .padding(.horizontal, Spacing.lg)
                    }
                    .padding(.bottom, Spacing.xxxl)
                }

                Button(action: complete) {
                    Group {
                        if isCompleting {
                            ProgressView().tint(.black)
                        } else {
                            Text(gear.isEmpty ? "Skip" : "Done")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(gear.isEmpty ? Color.secondary.opacity(0.2) : AppColors.accentPrimary)
                    .foregroundColor(gear.isEmpty ? .secondary : .black)
                    .cornerRadius(Spacing.radiusMedium)
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.lg)
                .disabled(isCompleting)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Skip") { complete() }
                        .foregroundColor(.secondary)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                GearAddEditView(ownedBy: user.id, onSave: { saved in
                    gear.append(saved)
                })
            }
        }
    }

    private func complete() {
        isCompleting = true
        Task {
            await AuthService.shared.refreshUser()
            await MainActor.run {
                isCompleting = false
                onComplete()
            }
        }
    }
}
