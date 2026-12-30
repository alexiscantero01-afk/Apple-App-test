import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ReglagesView: View {
    @Bindable var objectif: DailyTarget
    @Environment(\.dismiss) private var fermer
    @Query private var aliments: [FoodItem]
    @Query private var repas: [Repas]
    @Query(sort: \WeightEntry.date) private var poids: [WeightEntry]
    @Environment(\.modelContext) private var context
    @State private var importer = false
    @State private var choisi: URL?
    @State private var confirmer = false
    @State private var etat: String?
    @State private var nouvelleCle = ""
    @State private var etatCle = Cle.lire() == nil ? "Aucune clé enregistrée." : "Clé enregistrée."
    @State private var fichiers: [URL] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Calories par jour") {
                    champ("Objectif (kcal)", $objectif.calories)
                    Stepper("Ajuster de 50 kcal", value: $objectif.calories, in: 1200...6000, step: 50)
                }
                if let d = calculerDepense(poids, aliments).last?.valeur, d > 1500 {
                    Section("Suggestion (dépense estimée : \(Int(d)) kcal)") {
                        suggestion("Perdre doucement", d - 300)
                        suggestion("Maintenir", d)
                        suggestion("Prendre doucement", d + 300)
                    }
                }
                Section("Macros et magnésium") {
                    champ("Protéines (g)", $objectif.proteines)
                    champ("Lipides (g)", $objectif.lipides)
                    champ("Glucides (g)", $objectif.glucides)
                    champ("Magnésium min (mg)", $objectif.magMin)
                    champ("Magnésium cible (mg)", $objectif.magCible)
                    champ("Magnésium max (mg)", $objectif.magMax)
                }
                Section("Clé API Gemini") {
                    Text(etatCle).font(.footnote)
                    SecureField("Coller une nouvelle clé", text: $nouvelleCle)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("Enregistrer la clé") {
                        etatCle = Cle.enregistrer(nouvelleCle) ? "Clé enregistrée." : "Échec de l'enregistrement."
                        nouvelleCle = ""
                    }.disabled(nouvelleCle.isEmpty)
                    Button("Supprimer la clé", role: .destructive) {
                        Cle.enregistrer("")
                        etatCle = "Aucune clé enregistrée."
                    }
                }
                Section("Sauvegarde") {
                    Button("Restaurer une sauvegarde") { importer = true }
                    if let etat { Text(etat).font(.footnote) }
                }
                Section("Exporter mes données") {
                    Button("Préparer les fichiers") { preparer() }
                    if !fichiers.isEmpty {
                        ShareLink("Partager ou enregistrer", items: fichiers)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Réglages")
            .toolbar { Button("OK") { fermer() } }
            .fileImporter(isPresented: $importer, allowedContentTypes: [.json]) { resultat in
                if case .success(let url) = resultat { choisi = url; confirmer = true }
            }
            .confirmationDialog("Remplacer toutes les données actuelles ?", isPresented: $confirmer,
                                titleVisibility: .visible) {
                Button("Remplacer", role: .destructive) { restaurer() }
            }
        }
    }

    private func champ(_ titre: String, _ valeur: Binding<Double>) -> some View {
        LabeledContent(titre) {
            TextField(titre, value: valeur, format: .number)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func suggestion(_ titre: String, _ kcal: Double) -> some View {
        let v = max(1500, (kcal / 50).rounded() * 50)
        return Button("\(titre) : \(Int(v)) kcal") { objectif.calories = v }
    }

    private func restaurer() {
        guard let url = choisi else { return }
        do {
            try Sauvegarde.restaurer(url, dans: context, objectif: objectif)
            fichiers = []
            etat = "Données restaurées."
        } catch { etat = "Restauration impossible : choisis un fichier sauvegarde.json." }
    }

    private func preparer() {
        let dossier = FileManager.default.temporaryDirectory
        let contenus = [("journal.csv", Donnees.csv(aliments)),
                        ("nutritrack.txt", Donnees.complet(aliments, repas, poids, objectif))]
        fichiers = contenus.compactMap { nom, texte in
            let url = dossier.appendingPathComponent(nom)
            // BOM : Excel affiche correctement les accents.
            do { try ("\u{FEFF}" + texte).write(to: url, atomically: true, encoding: .utf8); return url }
            catch { return nil }
        }
        let json = dossier.appendingPathComponent("sauvegarde.json")
        if let data = try? Sauvegarde.fichier(aliments, repas, poids, objectif),
           (try? data.write(to: json, options: .atomic)) != nil {
            fichiers.append(json)
        }
    }
}
