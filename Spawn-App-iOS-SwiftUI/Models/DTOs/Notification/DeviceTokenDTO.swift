import Foundation

/// Data transfer object for registering a device token with the backend
struct DeviceTokenDTO: Codable, Sendable {
	/// The device token from APNS
	let token: String

	/// The platform (iOS, Android, etc.)
	let deviceType: String

	/// The user ID associated with this device token
	let userId: UUID

	/// Features this app version supports. The server holds back pushes that need one (e.g. "feedback resolved"
	/// needs `feedback_history`) until a device reports it, so every registration repeats the full list.
	var features: [String]? = DeviceTokenDTO.supportedFeatures

	static let supportedFeatures = ["feedback_history"]
}
