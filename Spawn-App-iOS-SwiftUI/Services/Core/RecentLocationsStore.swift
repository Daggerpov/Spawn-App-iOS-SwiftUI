//
//  RecentLocationsStore.swift
//  Spawn-App-iOS-SwiftUI
//
//  The places this user picked for their activities, newest first, kept on the device
//  (per user, so signing in as someone else doesn't show the previous person's places).
//  The location step lists them instead of hardcoded suggestions.
//

import CoreLocation
import Foundation

@MainActor
enum RecentLocationsStore {
	static let maxCount = 5
	/// Two picks closer than this are the same place, even if the name differs (e.g. the
	/// street address from the map pin vs. the place name from search).
	private static let samePlaceMeters: CLLocationDistance = 30

	private static func key(for userId: UUID?) -> String {
		"recentActivityLocations.\(userId?.uuidString ?? "anonymous")"
	}

	static func load(userId: UUID? = UserAuthViewModel.shared.spawnUser?.id, defaults: UserDefaults = .standard)
		-> [LocationDTO]
	{
		guard let data = defaults.data(forKey: key(for: userId)),
			let locations = try? JSONDecoder().decode([LocationDTO].self, from: data)
		else { return [] }
		return Array(locations.prefix(maxCount))
	}

	/// Puts `location` at the top of the list, dropping any earlier pick of the same place and
	/// keeping only the newest `maxCount`.
	static func record(
		_ location: LocationDTO, userId: UUID? = UserAuthViewModel.shared.spawnUser?.id,
		defaults: UserDefaults = .standard
	) {
		let updated = merged(location, into: load(userId: userId, defaults: defaults))
		guard let data = try? JSONEncoder().encode(updated) else { return }
		defaults.set(data, forKey: key(for: userId))
	}

	static func merged(_ location: LocationDTO, into existing: [LocationDTO]) -> [LocationDTO] {
		let name = location.name.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !name.isEmpty, location.latitude.isFinite, location.longitude.isFinite else { return existing }

		let here = CLLocation(latitude: location.latitude, longitude: location.longitude)
		let others = existing.filter { other in
			if other.name.caseInsensitiveCompare(name) == .orderedSame { return false }
			let there = CLLocation(latitude: other.latitude, longitude: other.longitude)
			return here.distance(from: there) > samePlaceMeters
		}
		var picked = location
		picked.name = name
		return Array(([picked] + others).prefix(maxCount))
	}
}
