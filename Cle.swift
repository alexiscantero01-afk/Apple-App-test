import Foundation
import Security
import CryptoKit

/// Clé Gemini gardée dans le trousseau de l'iPhone (jamais dans les exports).
enum Cle {
    private static var requete: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "NutriTrack",
         kSecAttrAccount as String: "gemini"]
    }

    static func lire() -> String? {
        var q = requete
        q[kSecReturnData as String] = true
        var resultat: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &resultat) == errSecSuccess,
              let data = resultat as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Une chaîne vide supprime la clé.
    @discardableResult
    static func enregistrer(_ valeur: String) -> Bool {
        let cle = valeur.trimmingCharacters(in: .whitespacesAndNewlines)
        SecItemDelete(requete as CFDictionary)
        guard !cle.isEmpty else { return true }
        var q = requete
        q[kSecValueData as String] = Data(cle.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }

    /// Importe la clé de CleLocale une seule fois par valeur (seule son empreinte est mémorisée).
    static func importerAuPremierLancement() {
        guard !CleLocale.gemini.isEmpty else { return }
        let empreinte = SHA256.hash(data: Data(CleLocale.gemini.utf8)).map { String(format: "%02x", $0) }.joined()
        guard UserDefaults.standard.string(forKey: "empreinteCle") != empreinte else { return }
        if enregistrer(CleLocale.gemini) { UserDefaults.standard.set(empreinte, forKey: "empreinteCle") }
    }
}
