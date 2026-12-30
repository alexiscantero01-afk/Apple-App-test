import Foundation

/// Résumé texte des données, pour le chat et l'export.
enum Donnees {
    static func jour(_ d: Date) -> String {
        d.formatted(.iso8601.year().month().day().dateSeparator(.dash))
    }

    static func csv(_ aliments: [FoodItem]) -> String {
        var lignes = ["date;aliment;grammes;kcal;proteines;lipides;glucides;magnesium_mg"]
        for a in aliments.sorted(by: { $0.date < $1.date }) {
            let nom = a.nom.replacingOccurrences(of: ";", with: ",").replacingOccurrences(of: "\n", with: " ")
            let n = [a.portionG, a.calories, a.proteines, a.lipides, a.glucides, a.magnesium]
                .map { String(Int($0.rounded())) }.joined(separator: ";")
            lignes.append("\(jour(a.date));\(nom);\(n)")
        }
        return lignes.joined(separator: "\n")
    }

    static func complet(_ aliments: [FoodItem], _ repas: [Repas], _ poids: [WeightEntry], _ o: DailyTarget?) -> String {
        var t = "Aujourd'hui : \(jour(.now))\n"
        if let o {
            t += "Objectifs par jour : \(Int(o.calories)) kcal, P \(Int(o.proteines)) g, L \(Int(o.lipides)) g, "
            t += "G \(Int(o.glucides)) g, magnésium \(Int(o.magCible)) mg\n"
        }
        t += "\nJOURNAL\n" + csv(aliments)
        t += "\n\nREPAS ENREGISTRÉS\n"
        for r in repas {
            let detail = r.ingredients.map { "\($0.nom) \(Int($0.grammes)) g" }.joined(separator: ", ")
            t += "\(r.nom) (\(Int(r.calories)) kcal) : \(detail)\n"
        }
        t += "\nPOIDS (kg)\n"
        for p in poids.sorted(by: { $0.date < $1.date }) {
            t += "\(jour(p.date)) : \(p.brut), tendance \(String(format: "%.1f", p.tendance))\n"
        }
        return t
    }
}
