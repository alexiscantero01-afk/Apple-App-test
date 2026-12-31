import SwiftUI
import SwiftData

struct BibliothequeView: View {
    let date: Date
    @Environment(\.dismiss) private var fermer
    @State private var recherche = ""
    @State private var categorie: String?
    @State private var choisi: Aliment?

    private var resultats: [Aliment] {
        Aliment.tous.filter {
            (categorie == nil || $0.categorie == categorie)
                && (recherche.isEmpty || $0.nom.localizedStandardContains(recherche))
        }
    }

    var body: some View {
        NavigationStack {
            List(resultats) { a in
                Button { choisi = a } label: {
                    HStack(spacing: 12) {
                        Text(a.emoji).font(.title2).frame(width: 44, height: 44)
                            .background(Color.gluc.opacity(0.14), in: Circle())
                        VStack(alignment: .leading) {
                            Text(a.nom).foregroundStyle(.primary)
                            Text("\(Int(a.kcal)) kcal pour 100 g").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(Color.kcal)
                    }
                }
            }
            .safeAreaInset(edge: .top) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        puce("Tout", nil)
                        ForEach(Aliment.categories, id: \.self) { puce($0, $0) }
                    }.padding(.horizontal)
                }.padding(.vertical, 8).background(.bar)
            }
            .searchable(text: $recherche, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle("Aliments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Terminé") { fermer() } }
            .sheet(item: $choisi) { QuantiteView(aliment: $0, date: date).presentationDetents([.medium]) }
        }
    }

    private func puce(_ titre: String, _ valeur: String?) -> some View {
        Button(titre) { categorie = valeur }
            .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
            .tint(categorie == valeur ? Color.kcal : Color.gray.opacity(0.4))
    }
}

private struct QuantiteView: View {
    let aliment: Aliment
    let date: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var fermer
    @State private var enUnites = true
    @State private var unites = 1.0
    @State private var grammes = 100.0

    var body: some View {
        let total = enUnites ? unites * aliment.poids : grammes
        let f = total / 100
        VStack(spacing: 16) {
            Text("\(aliment.emoji) \(aliment.nom)").font(.title3.bold())
            Picker("Mesure", selection: $enUnites) {
                Text(aliment.unite.capitalized).tag(true)
                Text("Grammes").tag(false)
            }.pickerStyle(.segmented)
            if enUnites {
                Stepper("\(unites.formatted()) × \(aliment.unite) (\(Int(total)) g)",
                        value: $unites, in: 0.5...20, step: 0.5)
            } else {
                HStack {
                    TextField("Grammes", value: $grammes, format: .number)
                        .keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    Text("g")
                }
            }
            Macros(kcal: aliment.kcal * f, p: aliment.p * f, f: aliment.l * f, c: aliment.g * f)
            Button {
                context.insert(FoodItem(nom: aliment.nom, calories: aliment.kcal * f, proteines: aliment.p * f,
                                        lipides: aliment.l * f, glucides: aliment.g * f,
                                        magnesium: aliment.mg * f, portionG: total, date: date))
                fermer()
            } label: { Text("Ajouter au journal").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.large).disabled(total <= 0)
        }.padding()
    }
}
