import XCTest

@testable import Spawn_App_iOS_SwiftUI

@MainActor
final class RecentLocationsTests: XCTestCase {
	private var defaults: UserDefaults!
	private let userId = UUID()

	override func setUp() {
		super.setUp()
		defaults = UserDefaults(suiteName: "RecentLocationsTests-\(UUID().uuidString)")
	}

	private func place(_ name: String, _ lat: Double, _ lon: Double) -> LocationDTO {
		LocationDTO(id: UUID(), name: name, latitude: lat, longitude: lon)
	}

	private func activity(creator: BaseUserDTO, location: LocationDTO?, createdAt: Date) -> FullFeedActivityDTO {
		FullFeedActivityDTO(id: UUID(), title: "t", location: location, creatorUser: creator, createdAt: createdAt)
	}

	private func user(_ id: UUID) -> BaseUserDTO {
		var u = BaseUserDTO.alexRivera
		u.id = id
		return u
	}

	func testNothingByDefault() {
		XCTAssertTrue(RecentLocationsStore.recents(userId: userId, activities: [], defaults: defaults).isEmpty)
		XCTAssertTrue(RecentLocationsStore.load(userId: userId, defaults: defaults).isEmpty)
	}

	func testRecordedPlacesComeNewestFirstWithoutDuplicates() {
		RecentLocationsStore.record(place("Funchal Marina", 32.6477, -16.9087), userId: userId, defaults: defaults)
		RecentLocationsStore.record(place("Cafe Do Museu", 32.6500, -16.9100), userId: userId, defaults: defaults)
		RecentLocationsStore.record(place("funchal marina", 32.6477, -16.9087), userId: userId, defaults: defaults)
		let names = RecentLocationsStore.load(userId: userId, defaults: defaults).map(\.name)
		XCTAssertEqual(names, ["funchal marina", "Cafe Do Museu"])
	}

	func testPlacesAreKeptPerUser() {
		RecentLocationsStore.record(place("Mine", 1, 1), userId: userId, defaults: defaults)
		XCTAssertTrue(RecentLocationsStore.load(userId: UUID(), defaults: defaults).isEmpty)
	}

	func testListIsCapped() {
		for i in 0..<10 {
			RecentLocationsStore.record(
				place("Place \(i)", 30 + Double(i), 10 + Double(i)), userId: userId, defaults: defaults)
		}
		let loaded = RecentLocationsStore.load(userId: userId, defaults: defaults)
		XCTAssertEqual(loaded.count, RecentLocationsStore.maxCount)
		XCTAssertEqual(loaded.first?.name, "Place 9")
	}

	func testPastOwnActivitiesFillTheListNewestFirst() {
		let me = user(userId)
		let someoneElse = user(UUID())
		let now = Date()
		let activities = [
			activity(creator: me, location: place("Old Spot", 10, 10), createdAt: now.addingTimeInterval(-1000)),
			activity(creator: someoneElse, location: place("Friend's Place", 20, 20), createdAt: now),
			activity(creator: me, location: place("New Spot", 30, 30), createdAt: now.addingTimeInterval(-10)),
			activity(creator: me, location: nil, createdAt: now),
		]
		let names = RecentLocationsStore.recents(userId: userId, activities: activities, defaults: defaults).map(\.name)
		XCTAssertEqual(names, ["New Spot", "Old Spot"])
	}

	func testPickedPlacesWinOverActivityHistoryAndDoNotRepeat() {
		let me = user(userId)
		RecentLocationsStore.record(place("Picked", 40, 40), userId: userId, defaults: defaults)
		let activities = [
			activity(creator: me, location: place("Picked", 40, 40), createdAt: Date()),
			activity(creator: me, location: place("Earlier", 50, 50), createdAt: Date().addingTimeInterval(-5)),
		]
		let names = RecentLocationsStore.recents(userId: userId, activities: activities, defaults: defaults).map(\.name)
		XCTAssertEqual(names, ["Picked", "Earlier"])
	}

	func testNoUbcPresetsAnywhere() {
		let names = RecentLocationsStore.recents(userId: userId, activities: [], defaults: defaults).map(\.name)
		for banned in ["Sauder", "Nest", "Thunderbird", "Starbucks"] {
			XCTAssertFalse(names.contains { $0.contains(banned) })
		}
	}
}
