import SwiftUI
import SwiftData
import Charts

struct PointCourbe: Identifiable {
    let date: Date
    let valeur: Double
    var marge = 0.0
    var id: Date { date }
}

/// Dépense = apport moyen − (variation du poids tendance × 7700 kcal/kg ÷ jours), sur 14 jours.
func calculerDepense(_ poids: [WeightEntry], _ aliments: [FoodItem]) -> [PointCourbe] {
    let cal = Calendar.current
    let jours = Dictionary(grouping: aliments) { cal.startOfDay(for: $0.date) }
        .mapValues { $0.reduce(0) { $0 + $1.calories } }
    return poids.compactMap { p -> PointCourbe? in
        let fin = cal.startOfDay(for: p.date)
        guard let debut = cal.date(byAdding: .day, value: -14, to: fin),
              let premier = poids.first(where: { $0.date >= debut }) else { return nil }
        let apports = jours.filter { $0.key >= debut && $0.key < fin }.map(\.value)
        let duree = p.date.timeIntervalSince(premier.date) / 86400
        guard apports.count >= 5, duree >= 5 else { return nil }
        let n = Double(apports.count)
        let moyenne = apports.reduce(0, +) / n
        let variance = apports.reduce(0) { $0 + ($1 - moyenne) * ($1 - moyenne) } / n
        let depense = moyenne - (p.tendance - premier.tendance) * 7700 / duree
        return PointCourbe(date: p.date, valeur: depense, marge: (variance / n).squareRoot())
    }
}

struct TrendsView: View {
    enum Periode: String, CaseIterable {
        case s = "1W", m = "1M", t = "3M", six = "6M", an = "1Y", tout = "All"
        var jours: Int {
            switch self { case .s: 7; case .m: 30; case .t: 91; case .six: 182; case .an: 365; case .tout: 36500 }
        }
    }

    @Environment(\.modelContext) private var context
    @Query(sort: \WeightEntry.date) private var poids: [WeightEntry]
    @Query private var aliments: [FoodItem]
    @State private var periode = Periode.m
    @State private var modePoids = true
    @State private var saisie: Double?

    var body: some View {
        let serie = modePoids ? poids.map { PointCourbe(date: $0.date, valeur: $0.tendance) }
                              : calculerDepense(poids, aliments)
        let depuis = Calendar.current.date(byAdding: .day, value: -periode.jours, to: .now) ?? .distantPast
        let visible = serie.filter { $0.date >= depuis }
        let unite = modePoids ? "kg" : "kcal"

        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Vue", selection: $modePoids) {
                        Text("Weight Trend").tag(true)
                        Text("Expenditure").tag(false)
                    }.pickerStyle(.segmented)

                    if let premier = visible.first, let dernier = visible.last {
                        HStack {
                            stat("Moyenne", visible.reduce(0) { $0 + $1.valeur } / Double(visible.count), unite)
                            stat("Différence", dernier.valeur - premier.valeur, unite)
                        }
                        graphique(visible, depuis).carte()
                    } else {
                        Text(modePoids ? "Ajoute une pesée pour voir ta courbe."
                                       : "Il faut au moins 5 jours de repas et de pesées.")
                            .foregroundStyle(.secondary).carte()
                    }
                    Picker("Période", selection: $periode) {
                        ForEach(Periode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Insights & Data").font(.headline)
                        variation(serie, 3, unite)
                        variation(serie, 7, unite)
                    }.carte()

                    HStack {
                        TextField("Poids du jour (kg)", value: $saisie, format: .number)
                            .keyboardType(.decimalPad)
                        Button("Add") { ajouter() }.buttonStyle(.borderedProminent)
                            .foregroundStyle(Color.fond).disabled((saisie ?? 0) <= 0)
                    }.carte()
                }.padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.fond)
            .navigationTitle(modePoids ? "Weight Trend" : "Expenditure")
        }
    }

    private func graphique(_ points: [PointCourbe], _ depuis: Date) -> some View {
        Chart {
            if modePoids {
                ForEach(poids.filter { $0.date >= depuis }) { p in
                    LineMark(x: .value("Date", p.date), y: .value("kg", p.brut),
                             series: .value("Série", "Balance"))
                        .foregroundStyle(.purple.opacity(0.4)).interpolationMethod(.catmullRom)
                }
            }
            ForEach(points) { p in
                if !modePoids {
                    AreaMark(x: .value("Date", p.date), yStart: .value("Bas", p.valeur - p.marge),
                             yEnd: .value("Haut", p.valeur + p.marge))
                        .foregroundStyle(Color.kcal.opacity(0.25)).interpolationMethod(.catmullRom)
                }
                LineMark(x: .value("Date", p.date), y: .value("Valeur", p.valeur),
                         series: .value("Série", "Tendance"))
                    .foregroundStyle(modePoids ? Color.purple : Color.kcal)
                    .interpolationMethod(.catmullRom).symbol(.circle).symbolSize(20)
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: 230)
    }

    private func stat(_ titre: String, _ v: Double, _ unite: String) -> some View {
        VStack(alignment: .leading) {
            Text(titre).font(.caption).foregroundStyle(.secondary)
            Text("\(v, specifier: "%.1f") \(unite)").font(.chiffre(22))
        }.carte()
    }

    private func variation(_ serie: [PointCourbe], _ jours: Int, _ unite: String) -> some View {
        let limite = serie.last.flatMap { Calendar.current.date(byAdding: .day, value: -jours, to: $0.date) }
        let ancien = limite.flatMap { l in serie.last { $0.date <= l } }
        let delta = ancien.flatMap { a in serie.last.map { $0.valeur - a.valeur } }
        return HStack {
            Text("\(jours) jours")
            Spacer()
            if let delta {
                Text("\(delta, specifier: "%+.1f") \(unite)").monospacedDigit()
                Image(systemName: delta >= 0 ? "arrow.up.right" : "arrow.down.right")
            } else {
                Text("Pas assez de données").foregroundStyle(.secondary)
            }
        }
    }

    private func ajouter() {
        guard let kg = saisie, kg > 0 else { return }
        var liste = poids
        if let existant = liste.first(where: { Calendar.current.isDateInToday($0.date) }) {
            existant.brut = kg
        } else {
            let nouveau = WeightEntry(brut: kg)
            context.insert(nouveau)
            liste.append(nouveau)
        }
        WeightEntry.recalculer(liste)
        saisie = nil
    }
}
