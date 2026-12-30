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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit()
                            .frame(maxHeight: 240).clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    HStack {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            Button("Prendre une photo", systemImage: "camera") { camera = true }
                        }
                        PhotosPicker(selection: $selection, matching: .images) {
                            Label("Choisir une photo", systemImage: "photo")
                        }
                    }.buttonStyle(.bordered).disabled(charge)

                    if charge { ProgressView("Analyse en cours…") }
                    if let erreur {
                        Text(erreur).font(.footnote).foregroundStyle(Color.prot)
                        if let image { Button("Réessayer") { analyser(image) } }
                    }
                    ForEach($plats) { $p in
                        VStack(spacing: 10) {
                            HStack {
                                Text(p.nom_plat).font(.headline)
                                Spacer()
                                Text("Confiance \(Int(p.indice_confiance * 100)) %")
                                    .font(.caption).foregroundStyle(.secondary)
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
                }.padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.fond)
            .navigationTitle("Analyse par photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fermer") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { enregistrer() }.disabled(plats.isEmpty || charge)
                }
            }
            .onChange(of: selection) { _, nouveau in
                Task {
                    guard let data = try? await nouveau?.loadTransferable(type: Data.self),
                          let photo = UIImage(data: data) else { return }
                    analyser(photo)
                }
            }
            .fullScreenCover(isPresented: $camera) {
                CameraPicker { analyser($0) }.ignoresSafeArea()
            }
        }
    }

    private func analyser(_ photo: UIImage) {
        image = photo
        plats = []
        erreur = nil
        charge = true
        Task { @MainActor in
            do { plats = try await GeminiVisionService().analyser(photo) }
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
