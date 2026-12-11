import Foundation

extension UUID {
    /// Deterministic ids for seeded rows. `group` is 8 hex characters; `index` fills the last block.
    static func seed(_ group: String, _ index: Int) -> UUID {
        let suffix = String(format: "%012X", index)
        let string = "\(group)-0000-4000-8000-\(suffix)"
        guard group.count == 8, index >= 0, let uuid = UUID(uuidString: string) else {
            preconditionFailure("Invalid seed UUID \(string)")
        }
        return uuid
    }
}
