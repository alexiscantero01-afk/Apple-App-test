import SwiftUI
import SwiftData
import VisionKit
import AVFoundation

struct ScanView: View {
    let date: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var fermer
    @State private var code = ""
    @State private var produit: FoodItem?   // valeurs pour 100 g
    @State private var grammes = 100.0
    @State private var charge = false
    @State private var erreur: String?
    @State private var cameraOK = false

    var body: some View {
        NavigationStack {
            Form {
                if cameraOK && produit == nil && !charge && erreur == nil {
                    Lecteur { lu in code = lu; chercher() }.frame(height: 260)
                }
                Section("Ou saisis le code") {
                    TextField("Code-barres", text: $code).keyboardType(.numberPad)
                    Button("Rechercher") { chercher() }.disabled(code.isEmpty || charge)
                }
                if charge { ProgressView() }
                if let erreur {
                    Text(erreur).foregroundStyle(Color.prot)
                    Button("Scanner à nouveau") { self.erreur = nil; code = "" }
                }
                if let p = produit {
                    Section(p.nom) {
                        LabeledContent("Quantité (g ou ml)") {
                            TextField("100", value: $grammes, format: .number)
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        }
                        let f = grammes / 100
                        Macros(kcal: p.calories * f, p: p.proteines * f, f: p.lipides * f, c: p.glucides * f)
                        Button("Ajouter au journal") {
                            context.insert(p.copie(grammes: grammes, date: date))
                            fermer()
                        }.disabled(grammes <= 0)
                        Button("Scanner un autre produit") { produit = nil; code = "" }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Code-barres")
            .toolbar { Button("Fermer") { fermer() } }
            .task {
                let autorise = await AVCaptureDevice.requestAccess(for: .video)
                cameraOK = autorise && DataScannerViewController.isSupported
            }
        }
    }

    private func chercher() {
        let c = code.filter(\.isNumber)
        guard !c.isEmpty, !charge else { return }
        produit = nil
        erreur = nil
        charge = true
        Task { @MainActor in
            do {
                produit = try await OpenFoodFacts.produit(c)
                grammes = 100
                if produit == nil { erreur = "Produit inconnu ou sans calories. Utilise + pour le saisir." }
            } catch { erreur = "Recherche impossible. Vérifie ta connexion et réessaie." }
            charge = false
        }
    }
}

enum OpenFoodFacts {
    static func produit(_ code: String) async throws -> FoodItem? {
        let champs = "product_name,product_name_fr,nutriments"
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=\(champs)")
        else { return nil }
        var requete = URLRequest(url: url)
        requete.setValue("NutriTrack/1.0 (usage personnel)", forHTTPHeaderField: "User-Agent")
        let (data, reponse) = try await URLSession.shared.data(for: requete)
        let statut = (reponse as? HTTPURLResponse)?.statusCode ?? 0
        if statut == 404 { return nil }
        guard statut == 200 else { throw URLError(.badServerResponse) }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let p = json?["product"] as? [String: Any],
              let n = p["nutriments"] as? [String: Any] else { return nil }
        func nombre(_ cle: String) -> Double? {
            (n[cle] as? NSNumber)?.doubleValue ?? (n[cle] as? String).flatMap { Double($0) }
        }
        guard let kcal = nombre("energy-kcal_100g") else { return nil }
        let noms = [p["product_name_fr"], p["product_name"]].compactMap { $0 as? String }
        return FoodItem(nom: noms.first { !$0.isEmpty } ?? "Produit \(code)", calories: kcal,
                        proteines: nombre("proteins_100g") ?? 0, lipides: nombre("fat_100g") ?? 0,
                        glucides: nombre("carbohydrates_100g") ?? 0,
                        magnesium: (nombre("magnesium_100g") ?? 0) * 1000)   // g → mg
    }
}

private struct Lecteur: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let s = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce])],
                                          isHighlightingEnabled: true)
        s.delegate = context.coordinator
        try? s.startScanning()
        return s
    }
    func updateUIViewController(_ s: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ s: DataScannerViewController, coordinator: Coordinator) {
        s.stopScanning()
    }
    func makeCoordinator() -> Coordinator { Coordinator(onCode) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onCode: (String) -> Void
        private var lu = false
        init(_ onCode: @escaping (String) -> Void) { self.onCode = onCode }

        func dataScanner(_ s: DataScannerViewController, didAdd items: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            guard !lu else { return }
            for item in items {
                if case .barcode(let b) = item, let code = b.payloadStringValue {
                    lu = true
                    onCode(code)
                    return
                }
            }
        }
    }
}
