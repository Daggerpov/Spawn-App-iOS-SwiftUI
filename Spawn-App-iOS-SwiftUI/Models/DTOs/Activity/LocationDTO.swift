//
//  LocationDTO.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Daniel Agapov on 11/6/24.
//

import Foundation

struct LocationDTO: Identifiable, Codable, Equatable, Sendable {
	var id: UUID
	var name: String
	var latitude: Double
	var longitude: Double

	init(id: UUID, name: String, latitude: Double, longitude: Double) {
		self.id = id
		self.name = name
		self.latitude = latitude
		self.longitude = longitude
	}
}
