import Foundation

enum PatchCatalog {

    enum Category: String, CaseIterable {
        case cache = "CACHE"
        case avatar = "AVATAR"
        case skin = "SKIN"
        case external = "EXTERNAL"
        case hologram = "HOLOGRAM"

        init?(remoteFeature: String?) {
            guard let feature = remoteFeature?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased(), !feature.isEmpty else {
                return nil
            }

            switch feature {
            case "cache", "cachê": self = .cache
            case "avatar": self = .avatar
            case "skin": self = .skin
            case "external": self = .external
            case "hologram", "holograma", "hologramas": self = .hologram
            default: return nil
            }
        }

        var remoteFeature: String {
            rawValue.lowercased()
        }
    }

    /// PatchHub records may still contain absolute resource links from the old
    /// panel host. Rebase that exact legacy host to the configured PatchHub
    /// origin; all other external hosts remain rejected.
    static func resolvePatchHubResourceURL(_ rawURL: String?, baseURL: URL) -> String? {
        let legacyHosts: Set<String> = ["painel.proxysystem.org"]
        guard let rawURL = rawURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawURL.isEmpty,
              let resolved = URL(string: rawURL, relativeTo: baseURL)?.absoluteURL,
              resolved.scheme?.lowercased() == "https",
              let host = resolved.host?.lowercased(),
              let baseHost = baseURL.host?.lowercased(),
              host == baseHost || legacyHosts.contains(host),
              resolved.user == nil,
              resolved.password == nil,
              resolved.port == nil || resolved.port == 443,
              var components = URLComponents(url: resolved, resolvingAgainstBaseURL: false) else {
            return nil
        }
        if host != baseHost {
            components.host = baseHost
            components.port = nil
        }
        components.scheme = "https"
        return components.url?.absoluteString
    }

    struct Entry: Identifiable {
        let id: Int
        let filename: String
        let displayName: String
        let category: Category
    }

    // Patch packages are supplied by the PatchHub online catalog.
    static let entries: [Entry] = []

    static func entry(forBundledFile filename: String) -> Entry? {
        if let match = entries.first(where: { $0.filename == filename }) {
            return match
        }
        if !filename.hasSuffix(".3105"), let match = entries.first(where: { $0.filename == filename + ".3105" }) {
            return match
        }
        return nil
    }

    static func displayName(forBundledFile filename: String) -> String? {
        entry(forBundledFile: filename)?.displayName
    }

    static func entries(in category: Category) -> [Entry] {
        entries.filter { $0.category == category }
    }
}
