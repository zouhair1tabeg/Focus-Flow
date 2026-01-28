import SwiftUI
import SwiftData

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct CategorySettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.name) private var categories: [Category]
    
    @State private var showingAddCategory = false
    @State private var newCategoryName = ""
    @State private var categoryToEdit: Category?
    @State private var editingName = ""
    @State private var editingColor = "#007AFF"
    
    // For color picker
    @State private var selectedColor: Color = .blue
    
    var body: some View {
        Form {
            Section("Mes Catégories") {
                if categories.isEmpty {
                    Text("Aucune catégorie")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(categories) { category in
                        HStack {
                            Circle()
                                .fill(Color(hex: category.hexColor))
                                .frame(width: 12, height: 12)
                            
                            if categoryToEdit?.id == category.id {
                                TextField("Nom", text: $editingName)
                                    .onSubmit {
                                        saveEdit(category)
                                    }
                                ColorPicker("Couleur", selection: $selectedColor)
                                    .labelsHidden()
                                
                                Button(action: {
                                    saveEdit(category)
                                }) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text(category.name)
                                Spacer()
                                Text("\(category.tasks?.count ?? 0) tâches")
                                    .foregroundStyle(.secondary)
                                    .font(.caption)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                deleteCategory(category)
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                            
                            Button {
                                startEditing(category)
                            } label: {
                                Label("Modifier", systemImage: "pencil")
                            }
                            .tint(.orange)
                        }
                        .contextMenu {
                            Button {
                                startEditing(category)
                            } label: {
                                Label("Modifier", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                deleteCategory(category)
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            
            Section {
                Button(action: { showingAddCategory = true }) {
                    Label("Nouvelle catégorie", systemImage: "plus")
                }
            }
        }
        .navigationTitle("Gestion des Catégories")
        .sheet(isPresented: $showingAddCategory) {
            NavigationStack {
                Form {
                    TextField("Nom de la catégorie", text: $newCategoryName)
                    ColorPicker("Couleur", selection: $selectedColor)
                }
                .navigationTitle("Nouvelle Catégorie")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Annuler") { showingAddCategory = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Ajouter") {
                            addCategory()
                        }
                        .disabled(newCategoryName.isEmpty)
                    }
                }
                .onAppear {
                    selectedColor = .blue // Reset color for new category
                    newCategoryName = ""
                }
            }
            .frame(minWidth: 300, minHeight: 200)
        }
    }
    
    private func addCategory() {
        let hex = selectedColor.toHex() ?? "#007AFF"
        let newCategory = Category(name: newCategoryName, hexColor: hex)
        modelContext.insert(newCategory)
        try? modelContext.save()
        showingAddCategory = false
    }
    
    private func startEditing(_ category: Category) {
        categoryToEdit = category
        editingName = category.name
        editingColor = category.hexColor
        selectedColor = Color(hex: category.hexColor)
    }
    
    private func saveEdit(_ category: Category) {
        category.name = editingName
        category.hexColor = selectedColor.toHex() ?? "#007AFF"
        try? modelContext.save()
        categoryToEdit = nil
    }
    
    private func deleteCategory(_ category: Category) {
        // Unlink tasks before deleting
        if let tasks = category.tasks {
            for task in tasks {
                task.category = nil
            }
        }
        modelContext.delete(category)
        try? modelContext.save()
    }
}

// Helper extension for Color to Hex since we use hex strings in model
extension Color {
    func toHex() -> String? {
        #if canImport(UIKit)
        let uiColor = UIColor(self)
        guard let components = uiColor.cgColor.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .relativeColorimetric, options: nil)?.components else {
            return nil
        }
        #elseif canImport(AppKit)
        let nsColor = NSColor(self)
        guard let converted = nsColor.usingColorSpace(.sRGB) else { return nil }
        let components: [CGFloat] = [converted.redComponent, converted.greenComponent, converted.blueComponent, converted.alphaComponent]
        #else
        return nil
        #endif

        guard components.count >= 3 else { return nil }

        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])
        let a: Float = components.count >= 4 ? Float(components[3]) : 1.0

        if a != 1.0 {
            return String(format: "%02lX%02lX%02lX%02lX", lroundf(r * 255), lroundf(g * 255), lroundf(b * 255), lroundf(a * 255))
        } else {
            return String(format: "%02lX%02lX%02lX", lroundf(r * 255), lroundf(g * 255), lroundf(b * 255))
        }
    }
}
