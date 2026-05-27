import SwiftUI

struct GearList: View {
    let user: User
    let isEditing: Bool

    @State private var gear: [Gear] = []
    @State private var isLoading = false
    @State private var showAddSheet = false
    @State private var editingGear: Gear?

    var body: some View {
        Group {
            if isLoading && gear.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 100)
            } else if gear.isEmpty {
                emptyState
            } else {
                gearSections
            }
        }
        .task { await loadGear() }
        .sheet(isPresented: $showAddSheet) {
            GearAddEditView(ownedBy: user.id, onSave: { saved in
                upsertLocal(saved)
            })
        }
        .sheet(item: $editingGear) { item in
            GearAddEditView(ownedBy: user.id, existingGear: item, onSave: { saved in
                upsertLocal(saved)
            }, onDelete: { deleted in
                deleteLocal(deleted)
                Task { try? await APIService.shared.deleteGear(gearId: deleted.id) }
            })
        }
    }

    private var gearSections: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            let bikes = gear.filter { $0.type == "bikes" }
            let other = gear.filter { $0.type != "bikes" }

            if !bikes.isEmpty {
                gearSection(title: "Bikes", items: bikes, icon: "bicycle")
            }

            let grouped = Dictionary(grouping: other, by: { $0.type })
            ForEach(Gear.allTypes.filter { $0 != "bikes" }, id: \.self) { type in
                if let items = grouped[type], !items.isEmpty {
                    gearSection(title: gearTypeLabel(type), items: items, icon: icon(for: type))
                }
            }

            if isEditing {
                Button(action: { showAddSheet = true }) {
                    Label("Add Gear", systemImage: "plus.circle.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.accentPrimary)
                }
                .padding(.top, Spacing.xs)
            }
        }
    }

    private func gearSection(title: String, items: [Gear], icon: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
            }

            VStack(spacing: Spacing.sm) {
                ForEach(items) { item in
                    GearItemRow(item: item, isEditing: isEditing) {
                        if isEditing { editingGear = item }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "bicycle")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text(isEditing ? "Add your bikes and gear" : "No gear added yet")
                .font(.subheadline)
                .foregroundColor(.secondary)
            if isEditing {
                Button(action: { showAddSheet = true }) {
                    Label("Add Gear", systemImage: "plus")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
    }

    private func loadGear() async {
        isLoading = true
        do {
            if isEditing {
                gear = try await APIService.shared.fetchMyGear()
            } else {
                gear = try await APIService.shared.fetchGearForUser(userId: user.id)
            }
        } catch {
            print("❌ Failed to load gear: \(error)")
        }
        isLoading = false
    }

    private func upsertLocal(_ updated: Gear) {
        if let idx = gear.firstIndex(where: { $0.id == updated.id }) {
            gear[idx] = updated
        } else {
            gear.append(updated)
        }
    }

    private func deleteLocal(_ deleted: Gear) {
        gear.removeAll { $0.id == deleted.id }
    }

    private func gearTypeLabel(_ type: String) -> String {
        switch type {
        case "clothes": return "Clothes"
        case "shoes": return "Shoes"
        case "bike parts": return "Bike Parts"
        case "protection": return "Protection"
        case "tech": return "Tech"
        case "accessories/other": return "Accessories"
        default: return type.capitalized
        }
    }

    private func icon(for type: String) -> String {
        switch type {
        case "clothes": return "tshirt.fill"
        case "shoes": return "shoeprints.fill"
        case "bike parts": return "wrench.and.screwdriver.fill"
        case "protection": return "shield.fill"
        case "tech": return "antenna.radiowaves.left.and.right"
        default: return "bag.fill"
        }
    }
}

// MARK: - Gear Item Row

struct GearItemRow: View {
    let item: Gear
    let isEditing: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)

                        if let brand = item.brand, !brand.isEmpty {
                            Text(brand)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Spacer()

                    HStack(spacing: Spacing.xs) {
                        Text(item.typeDisplayName)
                            .font(.system(size: 10))
                            .fontWeight(.medium)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(AppColors.accentPrimary.opacity(0.12))
                            .foregroundColor(AppColors.accentPrimary)
                            .cornerRadius(4)

                        if isEditing {
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                if let urlString = item.url, !urlString.isEmpty {
                    GearLinkPreviewView(urlString: urlString)
                }
            }
            .padding(Spacing.sm)
            .background(AppColors.backgroundPrimary)
            .cornerRadius(Spacing.radiusMedium)
        }
        .buttonStyle(.plain)
        .disabled(!isEditing && (item.url == nil || item.url!.isEmpty))
    }
}

// MARK: - OG Link Preview Card

struct GearLinkPreviewView: View {
    let urlString: String

    @State private var preview: OGPreview?
    @State private var isLoading = false

    var body: some View {
        Group {
            if isLoading {
                loadingSkeleton
            } else if let preview {
                richPreview(preview)
            } else {
                linkFallback
            }
        }
        .task { await load() }
    }

    private var loadingSkeleton: some View {
        HStack(spacing: Spacing.sm) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.1))
                .frame(width: 52, height: 36)
            VStack(alignment: .leading, spacing: 4) {
                RoundedRectangle(cornerRadius: 3).fill(Color.secondary.opacity(0.1)).frame(height: 10).frame(maxWidth: 120)
                RoundedRectangle(cornerRadius: 3).fill(Color.secondary.opacity(0.07)).frame(height: 8).frame(maxWidth: 80)
            }
            Spacer()
        }
        .padding(.vertical, Spacing.xs)
    }

    private func richPreview(_ preview: OGPreview) -> some View {
        Button(action: openURL) {
            HStack(spacing: Spacing.sm) {
                if let imageUrl = preview.imageUrl, let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Rectangle().fill(Color.secondary.opacity(0.1))
                    }
                    .frame(width: 52, height: 36)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }

                VStack(alignment: .leading, spacing: 2) {
                    if let title = preview.title {
                        Text(title)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                    }
                    Text(preview.domain ?? domainFromURL)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(Spacing.xs)
            .background(Color.secondary.opacity(0.06))
            .cornerRadius(Spacing.radiusSmall)
        }
        .buttonStyle(.plain)
    }

    private var linkFallback: some View {
        Button(action: openURL) {
            HStack(spacing: 4) {
                Image(systemName: "link")
                    .font(.caption2)
                Text(domainFromURL)
                    .font(.caption)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9))
            }
            .foregroundColor(AppColors.accentPrimary)
        }
        .buttonStyle(.plain)
    }

    private var domainFromURL: String {
        URL(string: urlString)?.host ?? urlString
    }

    private func openURL() {
        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }

    private func load() async {
        guard !urlString.isEmpty else { return }
        isLoading = true
        preview = try? await APIService.shared.fetchOGPreview(url: urlString)
        isLoading = false
    }
}
