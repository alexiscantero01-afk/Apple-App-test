import SwiftUI
import Observation

@Observable final class DetailViewModel {
    enum Unite: String, CaseIterable { case g, portion, kcal, P, F, C }
    var unite: Unite = .g
    var saisie = ""
    private var remplacer = true

    private func parGramme(_ i: FoodItem) -> Double {
        let base = max(i.portionG, 1)
        switch unite {
        case .g: return 1
        case .portion: return 1 / base
        case .kcal: return i.calories / base
        case .P: return i.proteines / base
        case .F: return i.lipides / base
        case .C: return i.glucides / base
        }
    }

    /// Accepte "150", "1.5", "1/2" et "1 1/2".
    private var valeur: Double {
        saisie.split(separator: " ").reduce(0) { total, bloc in
            let n = bloc.split(separator: "/").compactMap { Double($0) }
            if n.count == 2, n[1] != 0 { return total + n[0] / n[1] }
            return total + (n.first ?? 0)
        }
    }

    func grammes(_ i: FoodItem) -> Double {
        let r = parGramme(i)
        return r > 0 ? valeur / r : 0
    }

    func choisir(_ nouvelle: Unite, _ i: FoodItem) {
        let g = saisie.isEmpty ? i.portionG : grammes(i)
        unite = nouvelle
        saisie = String(format: "%.1f", g * parGramme(i)).replacingOccurrences(of: ".0", with: "")
        remplacer = true
    }

    func taper(_ t: String) {
        if t == "⌫" { if !saisie.isEmpty { saisie.removeLast() } }
        else if remplacer { saisie = t }
        else if saisie.count < 8 { saisie += t }
        remplacer = false
    }
}
