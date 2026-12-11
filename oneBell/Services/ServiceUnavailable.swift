import Foundation

enum ServiceUnavailable: Error, Equatable {
    case notImplemented(feature: String)
}
