import SwiftUI
import SwiftData
import PhotosUI

struct CameraMacroView: View {
    let date: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var fermer
    @State private var selection: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var plats: [PlatDetecte] = []
    @State private var charge = false
    @State private var erreur: String?
    @State private var camera = false
    @State private var description = ""
    private let suggestions = ["Cuit à l'huile", "Sans sauce", "Pesé cru", "Grande portion"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    apercu
                    HStack {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            Button { camera = true } label: {
                                Label(image == nil ? "Photo" : "Reprendre", systemImage: "camera")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        PhotosPicker(selection: $selection, matching: .images) {
                            Label("Galerie", systemImage: "photo").frame(maxWidth: .infinity)
                        }
                    }.buttonStyle(.bordered).controlSize(.large).disabled(charge)
                    saisie
                    Button { if let image { analyser(image) } } label: {
                        HStack {
                            if charge { ProgressView() } else { Image(systemName: "sparkles") }
                            Text(charge ? "Analyse en cours…" : plats.isEmpty ? "Analyser le repas" : "Relancer l'analyse")
                        }.font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large).disabled(image == nil || charge)
                    if let erreur { Text(erreur).font(.footnote).foregroundStyle(Color.prot).carte() }
                    if !plats.isEmpty { resultats }
                }.padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.fond)
            .navigationTitle("Analyse par photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fermer") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Valider") { enregistrer() }.disabled(plats.isEmpty || charge)
                }
            }
            .onChange(of: selection) { _, nouveau in
                Task {
                    guard let data = try? await nouveau?.loadTransferable(type: Data.self),
                          let photo = UIImage(data: data) else { return }
                    nouvellePhoto(photo)
                }
            }
            .fullScreenCover(isPresented: $camera) {
                CameraPicker { nouvellePhoto($0) }.ignoresSafeArea()
            }
        }
    }

    private var apercu: some View {
        Color.carte.frame(height: 230)
            .overlay {
                if let image { Image(uiImage: image).resizable().scaledToFill() }
                else { Label("Ajoute une photo du repas", systemImage: "fork.knife").foregroundStyle(.secondary) }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var saisie: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Précisions (facultatif)").font(.headline)
            TextField("Ex. : 150 g de poulet à l'huile d'olive, riz pesé cuit", text: $description, axis: .vertical)
                .lineLimit(2...5)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(suggestions, id: \.self) { s in
                        Button(s) { description += description.isEmpty ? s : ", \(s)" }
                    }
                }.buttonStyle(.bordered).buttonBorderShape(.capsule).font(.caption)
            }
        }.carte().disabled(charge)
    }

    @ViewBuilder private var resultats: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Total du repas").font(.headline)
            Macros(kcal: total(\.calories), p: total(\.proteines_g), f: total(\.lipides_g), c: total(\.glucides_g))
        }.carte()
        ForEach($plats) { $p in
            VStack(spacing: 10) {
                HStack {
                    Text(p.nom_plat).font(.headline)
                    Spacer()
                    Text("Confiance \(Int(p.indice_confiance * 100)) %").font(.caption).foregroundStyle(.secondary)
                }
                HStack {
                    TextField("g", value: $p.grammes, format: .number)
                        .keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    Text("g")
                    Button(role: .destructive) { plats.removeAll { $0.id == p.id } }
                        label: { Image(systemName: "trash") }
                }
                Macros(kcal: p.calories * p.facteur, p: p.proteines_g * p.facteur,
                       f: p.lipides_g * p.facteur, c: p.glucides_g * p.facteur)
            }.carte()
        }
    }

    private func total(_ k: KeyPath<PlatDetecte, Double>) -> Double {
        plats.reduce(0) { $0 + $1[keyPath: k] * $1.facteur }
    }

    private func nouvellePhoto(_ photo: UIImage) {
        image = photo
        plats = []
        erreur = nil
    }

    private func analyser(_ photo: UIImage) {
        plats = []
        erreur = nil
        charge = true
        Task { @MainActor in
            do { plats = try await GeminiVisionService().analyser(photo, description: description) }
            catch { erreur = error.localizedDescription }
            charge = false
        }
    }

    private func enregistrer() {
        for p in plats where p.grammes > 0 {
            context.insert(FoodItem(nom: p.nom_plat, calories: p.calories * p.facteur,
                                    proteines: p.proteines_g * p.facteur,
                                    lipides: p.lipides_g * p.facteur,
                                    glucides: p.glucides_g * p.facteur,
                                    magnesium: p.magnesium_mg * p.facteur, portionG: p.grammes, date: date))
        }
        fermer()
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let onPhoto: (UIImage) -> Void
    @Environment(\.dismiss) private var fermer

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPhoto(image) }
            parent.fermer()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.fermer() }
    }
}
