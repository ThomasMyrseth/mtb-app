import SwiftUI

struct GearAddEditView: View {
    @Environment(\.dismiss) private var dismiss

    let ownedBy: UUID
    let existingGear: Gear?
    let onSave: (Gear) -> Void
    let onDelete: ((Gear) -> Void)?

    @State private var name: String
    @State private var brand: String
    @State private var type: String
    @State private var description: String
    @State private var url: String
    @State private var isSaving = false
    @State private var showDeleteConfirm = false
    @State private var error: String?

    init(ownedBy: UUID, existingGear: Gear? = nil, onSave: @escaping (Gear) -> Void, onDelete: ((Gear) -> Void)? = nil) {
        self.ownedBy = ownedBy
        self.existingGear = existingGear
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: existingGear?.name ?? "")
        _brand = State(initialValue: existingGear?.brand ?? "")
        _type = State(initialValue: existingGear?.type ?? "bikes")
        _description = State(initialValue: existingGear?.description ?? "")
        _url = State(initialValue: existingGear?.url ?? "")
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Item Details") {
                    TextField("Name", text: $name)
                    TextField("Brand", text: $brand)
                    Picker("Type", selection: $type) {
                        ForEach(Gear.allTypes, id: \.self) { t in
                            Text(gearTypeLabel(t)).tag(t)
                        }
                    }
                }

                Section("Description") {
                    TextField("Optional description", text: $description, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section("Product Link") {
                    TextField("https://...", text: $url)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                if let error {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }

                if existingGear != nil {
                    Section {
                        Button("Delete", role: .destructive) {
                            showDeleteConfirm = true
                        }
                    }
                }
            }
            .navigationTitle(existingGear == nil ? "Add Gear" : "Edit Gear")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") { save() }
                            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .confirmationDialog("Delete this item?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let gear = existingGear {
                        onDelete?(gear)
                        dismiss()
                    }
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        isSaving = true
        error = nil

        let gear = Gear(
            id: existingGear?.id ?? UUID(),
            createdAt: existingGear?.createdAt ?? Date(),
            ownedBy: ownedBy,
            name: trimmedName,
            description: description.isEmpty ? nil : description,
            type: type,
            brand: brand.isEmpty ? nil : brand,
            url: url.isEmpty ? nil : url
        )

        Task {
            do {
                let saved = try await APIService.shared.upsertGear(gear)
                await MainActor.run {
                    isSaving = false
                    onSave(saved)
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    self.error = error.localizedDescription
                }
            }
        }
    }

    private func gearTypeLabel(_ type: String) -> String {
        switch type {
        case "bikes": return "Bike"
        case "clothes": return "Clothes"
        case "shoes": return "Shoes"
        case "bike parts": return "Bike Parts"
        case "protection": return "Protection"
        case "tech": return "Tech"
        case "accessories/other": return "Accessories / Other"
        default: return type.capitalized
        }
    }
}
