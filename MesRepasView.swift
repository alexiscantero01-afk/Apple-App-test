import SwiftUI
import SwiftData

struct MesRepasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Repas.nom) private var repas: [Repas]
    @State private var edite: Repas?
    @State private var nouveau = false
    @State private var ajoute: String?

    var body: some View {
        NavigationStack {
            List {
                if repas.isEmpty { Text("Crée ton shake avec +, puis ajoute-le au journal en un geste.") }
                if let ajoute { Text("\(ajoute) ajouté au journal").foregroundStyle(Color.gluc) }
                ForEach(repas) { r in
                    HStack {
                        Button { edite = r } label: {
                            VStack(alignment: .leading) {
                                Text(r.nom)
                                Text("\(Int(r.calories)) kcal").font(.caption).foregroundStyle(.secondary)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Button("Ajouter") {
                            context.insert(r.versJournal())
                            ajoute = r.nom
                        }.buttonStyle(.bordered)
                    }.buttonStyle(.borderless)
                }
                .onDelete { for i in $0 { context.delete(repas[i]) } }
            }
            .navigationTitle("Mes repas")
            .toolbar { Button { nouveau = true } label: { Image(systemName: "plus") } }
            .sheet(isPresented: $nouveau) { EditeurRepasView(repas: nil) }
            .sheet(item: $edite) { EditeurRepasView(repas: $0) }
        }
    }
}

struct EditeurRepasView: View {
    let repas: Repas?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var fermer
    @Query(sort: \FoodItem.date, order: .reverse) private var historique: [FoodItem]
    @State private var nom = ""
    @State private var liste: [Ingredient] = []
    @State private var enCours: UUID?
    @State private var aliment = ""
    @State private var grammes = 100.0
    @State private var v = [0.0, 0, 0, 0, 0]   // pour 100 g
    private let champs = ["Calories", "Protéines (g)", "Lipides (g)", "Glucides (g)", "Magnésium (mg)"]

    private var connus: [FoodItem] {
        var vus = Set<String>()
        return historique.filter { vus.insert($0.nom).inserted }
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nom (ex. Shake du matin)", text: $nom)
                Section("Ingrédients, \(Int(liste.reduce(0) { $0 + $1.calories })) kcal") {
                    ForEach(liste) { i in
                        Button("\(i.nom), \(Int(i.grammes)) g, \(Int(i.calories)) kcal") { modifier(i) }
                    }
                        .onDelete { liste.remove(atOffsets: $0); enCours = nil }
                }
                Section(enCours == nil ? "Nouvel ingrédient" : "Modifier l'ingrédient") {
                    Menu("Reprendre un aliment du journal") {
                        ForEach(connus.prefix(30)) { a in Button(a.nom) { reprendre(a) } }
                    }
                    TextField("Aliment", text: $aliment)
                    champ("Quantité (g ou ml)", $grammes)
                    ForEach(champs.indices, id: \.self) { i in champ("\(champs[i]) pour 100 g", $v[i]) }
                    Button(enCours == nil ? "Ajouter l'ingrédient" : "Mettre à jour") { ajouter() }.disabled(aliment.isEmpty || grammes <= 0)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(repas == nil ? "Nouveau repas" : "Modifier")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { enregistrer() }.disabled(nom.isEmpty || liste.isEmpty)
                }
            }
            .onAppear {
                if let repas, nom.isEmpty { nom = repas.nom; liste = repas.ingredients }
            }
        }
    }

    private func champ(_ titre: String, _ valeur: Binding<Double>) -> some View {
        LabeledContent(titre) {
            TextField("0", value: valeur, format: .number)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func reprendre(_ a: FoodItem) {
        let f = 100 / max(a.portionG, 1)
        aliment = a.nom
        grammes = a.portionG
        v = [a.calories * f, a.proteines * f, a.lipides * f, a.glucides * f, a.magnesium * f]
    }

    private func modifier(_ i: Ingredient) {
        let f = 100 / max(i.grammes, 1)
        enCours = i.id
        aliment = i.nom
        grammes = i.grammes
        v = [i.calories * f, i.proteines * f, i.lipides * f, i.glucides * f, i.magnesium * f]
    }

    private func ajouter() {
        let f = grammes / 100
        let neuf = Ingredient(nom: aliment, grammes: grammes, calories: v[0] * f, proteines: v[1] * f,
                              lipides: v[2] * f, glucides: v[3] * f, magnesium: v[4] * f)
        if let k = liste.firstIndex(where: { $0.id == enCours }) { liste[k] = neuf }
        else { liste.append(neuf) }
        enCours = nil
        aliment = ""
        v = [0, 0, 0, 0, 0]
    }

    private func enregistrer() {
        if let repas { repas.nom = nom; repas.ingredients = liste }
        else { context.insert(Repas(nom: nom, ingredients: liste)) }
        fermer()
    }
}
