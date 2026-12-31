import SwiftUI
import SwiftData

struct FoodLogView: View {
    @Query(sort: \FoodItem.date, order: .reverse) private var aliments: [FoodItem]
    @Query private var objectifs: [DailyTarget]
    @Environment(\.modelContext) private var context
    @Query(sort: \Repas.nom) private var repas: [Repas]
    @State private var jour = Date.now
    @State private var recherche = ""
    @State private var choisi: FoodItem?
    @State private var photo = false
    @State private var ajout = false
    @State private var scan = false
    @State private var bibliotheque = false
    @State private var reglages = false

    private var duJour: [FoodItem] { aliments.filter { Calendar.current.isDate($0.date, inSameDayAs: jour) } }

    private func uniques(_ liste: [FoodItem]) -> [FoodItem] {
        var vus = Set<String>()
        return liste.filter { vus.insert($0.nom).inserted }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    DatePicker("Jour", selection: $jour, in: ...Date.now, displayedComponents: .date)
                    if !repas.isEmpty {
                        Menu("Ajouter un de mes repas") {
                            ForEach(repas) { r in
                                Button(r.nom) {
                                    let a = r.versJournal()
                                    a.date = jour
                                    context.insert(a)
                                }
                            }
                        }
                    }
                    resume
                    if recherche.isEmpty { favoris; chronologie }
                    else {
                        ForEach(uniques(aliments.filter { $0.nom.localizedCaseInsensitiveContains(recherche) })) { ligne($0) }
                    }
                }.padding()
            }
            .background(Color.fond)
            .navigationTitle("Journal")
            .searchable(text: $recherche, prompt: "Rechercher un aliment")
            .toolbar {
                Button { reglages = true } label: { Image(systemName: "gearshape") }
                Button { bibliotheque = true } label: { Image(systemName: "books.vertical") }
                Button { scan = true } label: { Image(systemName: "barcode.viewfinder") }
                Button { ajout = true } label: { Image(systemName: "plus") }
                Button { photo = true } label: { Label("IA", systemImage: "sparkles").labelStyle(.titleAndIcon) }
            }
            .sheet(item: $choisi) { FoodDetailView(item: $0, date: jour) }
            .sheet(isPresented: $photo) { CameraMacroView(date: jour) }
            .sheet(isPresented: $bibliotheque) { BibliothequeView(date: jour) }
            .sheet(isPresented: $scan) { ScanView(date: jour) }
            .sheet(isPresented: $ajout) { AjoutRapideView(date: jour) }
            .sheet(isPresented: $reglages) {
                if let o = objectifs.first { ReglagesView(objectif: o) }
            }
        }
    }

    private var resume: some View {
        let o = objectifs.first ?? DailyTarget()
        let kcal = duJour.reduce(0) { $0 + $1.calories }
        return VStack(spacing: 14) {
            Text("\(Int(kcal)) / \(Int(o.calories)) kcal").font(.chiffre(28))
            Macros(kcal: kcal, p: duJour.reduce(0) { $0 + $1.proteines },
                   f: duJour.reduce(0) { $0 + $1.lipides }, c: duJour.reduce(0) { $0 + $1.glucides })
            BarreCible(titre: "Magnésium", valeur: duJour.reduce(0) { $0 + $1.magnesium },
                       mini: o.magMin, cible: o.magCible, maxi: o.magMax)
        }.carte()
    }

    @ViewBuilder private var favoris: some View {
        let liste = uniques(aliments.filter(\.favori))
        if !liste.isEmpty {
            Text("Favoris").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(liste) { a in
                        Button { choisi = a } label: {
                            VStack {
                                Image(systemName: "fork.knife.circle.fill").font(.largeTitle)
                                Text(a.nom).font(.caption2).lineLimit(1)
                            }.frame(width: 70)
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder private var chronologie: some View {
        let groupes = Dictionary(grouping: duJour) { Calendar.current.component(.hour, from: $0.date) }
        if groupes.isEmpty {
            Text("Rien pour l'instant. Ajoute un aliment avec + ou prends ton assiette en photo avec IA.")
                .foregroundStyle(.secondary)
        }
        ForEach(groupes.keys.sorted(), id: \.self) { h in
            Text("\(h) h").font(.chiffre(15)).foregroundStyle(.secondary)
            ForEach(groupes[h] ?? []) { ligne($0) }
        }
    }

    private func ligne(_ a: FoodItem) -> some View {
        Button { choisi = a } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(a.nom).font(.subheadline.weight(.medium))
                Text("\(Int(a.calories)) kcal   \(Int(a.proteines)) P   \(Int(a.lipides)) L   \(Int(a.glucides)) G   \(Int(a.portionG)) g")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }.carte()
        }.buttonStyle(.plain)
    }
}

struct AjoutRapideView: View {
    let date: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var fermer
    @State private var nom = ""
    @State private var v = [0.0, 0, 0, 0, 0]
    private let champs = ["Calories (kcal)", "Protéines (g)", "Lipides (g)", "Glucides (g)", "Magnésium (mg)"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nom", text: $nom)
                Section("Valeurs pour 100 g") {
                    ForEach(champs.indices, id: \.self) { i in
                        LabeledContent(champs[i]) {
                            TextField("0", value: $v[i], format: .number)
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
            .navigationTitle("Ajout rapide")
            .toolbar {
                Button("Add") {
                    context.insert(FoodItem(nom: nom, calories: v[0], proteines: v[1],
                                            lipides: v[2], glucides: v[3], magnesium: v[4], date: date))
                    fermer()
                }.disabled(nom.isEmpty)
            }
        }
    }
}
