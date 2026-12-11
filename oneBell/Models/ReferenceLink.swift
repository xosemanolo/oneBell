import Foundation

enum ReferenceLink {
    enum Problem: Error, Equatable, LocalizedError {
        case invalid

        var errorDescription: String? {
            "Use an http or https link, or leave the field blank."
        }
    }

    /// Blank input is allowed and means no link. Anything else must be http or https with a host.
    static func parse(_ raw: String?) throws -> URL? {
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty else { return nil }
        guard let components = URLComponents(string: trimmed),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host,
              !host.isEmpty,
              let url = components.url else {
            throw Problem.invalid
        }
        return url
    }

    static func url(from raw: String?) -> URL? {
        (try? parse(raw)) ?? nil
    }
}
