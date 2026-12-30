import Foundation

enum LegalLinks {
    static let privacyPolicyURL = URL(string: "https://github.com/lanray07/FixLens-AR/blob/main/PRIVACY_POLICY.md")!
    static let termsOfUseURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

enum AppLanguage {
    static let choices = "ar-SA bn-IN ca zh-Hans zh-Hant hr cs da nl-NL en-AU en-CA en-GB en-US fi fr-FR fr-CA de-DE el gu-IN he hi hu id it ja kn-IN ko ms ml-IN mr-IN nb or-IN pl pt-BR pt-PT pa-IN ro ru sk sl es-MX es-ES sv ta-IN te-IN th tr uk ur-PK vi".components(separatedBy: " ")
    static var locale: Locale {
        let chosen = UserDefaults.standard.string(forKey: "language") ?? ""
        return Locale(identifier: chosen.isEmpty ? Locale.preferredLanguages.first ?? "en" : chosen)
    }

    static func resource(_ locale: Locale) -> String {
        let code = locale.language.languageCode?.identifier ?? "en"
        if code == "zh" { return locale.language.script?.identifier == "Hant" ? "zh-Hant" : "zh-Hans" }
        if code == "pt" { return locale.region?.identifier == "BR" ? "pt-BR" : "pt-PT" }
        return code == "no" ? "nb" : code
    }

    static let bundles: [String: Bundle] = Dictionary(uniqueKeysWithValues: Bundle.main.localizations.compactMap { code -> (String, Bundle)? in
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj"), let bundle = Bundle(path: path) else { return nil }
        return (code, bundle)
    })
}

func tr(_ key: String) -> String {
    let code = AppLanguage.resource(AppLanguage.locale)
    return AppLanguage.bundles[code]?.localizedString(forKey: key, value: key, table: "Interface") ?? key
}

extension Date {
    var localDate: String { formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(AppLanguage.locale)) }
    var localTimestamp: String { formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(AppLanguage.locale)) }
}
