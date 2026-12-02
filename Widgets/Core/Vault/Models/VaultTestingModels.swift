//
//  VaultTestingModels.swift
//  Widgets
//
//  Created by Dom Montalto on 18/9/2026.
//

import SwiftUI

struct VaultTestCategory: Identifiable, Hashable {
    let id: String
    let name: String
    let backgroundName: String
    let tileName: String
    let systemImage: String
    var iconName: String?
}

enum VaultTestAvailability: String, CaseIterable, Identifiable {
    case atHomeKit = "At Home Kit"
    case inPerson = "In Person"
    case homeVisit = "Home Visit"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .atHomeKit: "cross.case"
        case .inPerson: "figure.walk"
        case .homeVisit: "house"
        }
    }

    var tint: Color {
        switch self {
        case .atHomeKit: .defaultOrange
        case .inPerson, .homeVisit: .defaultBlue
        }
    }

    func fulfilment(at clinic: VaultTestingClinic) -> BrightCheckoutFulfilment {
        switch self {
        case .atHomeKit: .shipped
        case .homeVisit: .delivered
        case .inPerson: .inPerson(name: clinic.name, address: clinic.address)
        }
    }
}

enum LabProvider: String, Hashable, CaseIterable {
    case junction
    case eirly

    var title: String {
        switch self {
        case .junction: "Junction"
        case .eirly: "Eirly"
        }
    }

    var countryCode: String {
        switch self {
        case .junction: "US"
        case .eirly: "AU"
        }
    }

    var website: URL? {
        switch self {
        case .junction: URL(string: "https://www.junction.com")
        case .eirly: URL(string: "https://eirly.health")
        }
    }
}

struct VaultClinicTest: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let categoryIds: [String]
    let included: [String]
    let availability: [VaultTestAvailability]
    // The demo clinics leave it out; the lab catalogue always sets it, nil meaning price on request.
    var price: Double? = 499.99
    var currency = "AUD"
    var labTestId: String?
    var labProvider: LabProvider?

    var type: VaultTestAvailability {
        availability.first ?? .inPerson
    }

    var categoryId: String? {
        categoryIds.first
    }

    var priceText: String {
        guard let price else { return Constants.priceOnRequest }
        return Decimal(price).formatted(.currency(code: currency.uppercased()).locale(.bright))
    }

    // Eirly checkout charges its quote: the tests plus service fee, collection fee and GST.
    var priceNote: String? {
        labProvider == .eirly && price != nil ? Constants.auFeesNote : nil
    }

    private enum Constants {
        static let priceOnRequest = "Price on request"
        static let auFeesNote = "+ fees & GST"
    }
}

struct VaultTestingClinic: Identifiable, Hashable {
    let id: String
    let name: String
    let address: String
    let distanceKm: Double
    let latitude: Double
    let longitude: Double
    let services: [String]
    let tests: [VaultClinicTest]
    var shipsToYou = false

    var distance: String {
        shipsToYou ? "Ships to you" : String(format: "%.1f km away", distanceKm)
    }

    var provider: LabProvider? {
        LabProvider(rawValue: id)
    }

    var categories: [VaultTestCategory] {
        VaultTestCategory.all.filter { offers($0.id) }
    }

    func offers(_ categoryId: String) -> Bool {
        tests.contains { $0.categoryIds.contains(categoryId) }
    }

    func tests(in categoryId: String) -> (primary: [VaultClinicTest], also: [VaultClinicTest]) {
        let byName: (VaultClinicTest, VaultClinicTest) -> Bool = {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        return (
            tests.filter { $0.categoryId == categoryId }.sorted(by: byName),
            tests.filter { $0.categoryId != categoryId && $0.categoryIds.contains(categoryId) }.sorted(by: byName)
        )
    }
}

struct VaultTestDelivery: Hashable {
    let arrivesOn: Date
    var progress: Double
    var deliveredAt: Date?

    var status: String {
        guard let deliveredAt else { return "Arrives \(arrivesOn.formatted(.brightWeekday))" }
        return "Delivered: \(deliveredAt.formatted(.brightTimestamp))"
    }
}

struct VaultTestOrder: Identifiable, Hashable {
    let id = UUID()
    let number: String
    let test: VaultClinicTest
    let clinic: VaultTestingClinic
    let type: VaultTestAvailability
    let placedAt: Date
    var scheduledAt: Date?
    var address: String?
    var delivery: VaultTestDelivery?
    var paymentMethod: BrightPaymentMethod?
    var labOrderId: String?

    var reference: String {
        "Order #\(number)"
    }

    static func newNumber() -> String {
        String(Int.random(in: 100_000...999_999))
    }
}

extension VaultTestOrder {
    init(
        number: String = VaultTestOrder.newNumber(),
        test: VaultClinicTest,
        clinic: VaultTestingClinic,
        type: VaultTestAvailability,
        details: BrightCheckoutDetails,
        labOrderId: String? = nil
    ) {
        let fulfilment = type.fulfilment(at: clinic)
        self.init(
            number: number,
            test: test,
            clinic: clinic,
            type: type,
            placedAt: .now,
            scheduledAt: fulfilment.needsShipping ? nil : Constants.scheduledAt,
            address: details.address?.street ?? clinic.address,
            delivery: fulfilment.needsShipping ? Constants.delivery : nil,
            paymentMethod: details.paymentMethod,
            labOrderId: labOrderId
        )
    }

    private enum Constants {
        static let appointmentDays = 2
        static let deliveryDays = 3
        static let startingProgress = 0.25

        static var scheduledAt: Date {
            Calendar.autoupdatingCurrent.date(byAdding: .day, value: appointmentDays, to: .now) ?? .now
        }

        static var delivery: VaultTestDelivery {
            let arrives = Calendar.autoupdatingCurrent.date(byAdding: .day, value: deliveryDays, to: .now) ?? .now
            return VaultTestDelivery(arrivesOn: arrives, progress: startingProgress)
        }
    }
}

enum VaultTestingSortOrder: String, CaseIterable, Identifiable {
    case proximity = "Proximity"
    case alphabetical = "Alphabetical"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .proximity: "location"
        case .alphabetical: "textformat.abc"
        }
    }

    func sorted(_ clinics: [VaultTestingClinic]) -> [VaultTestingClinic] {
        switch self {
        case .proximity:
            clinics.sorted { $0.distanceKm < $1.distanceKm }
        case .alphabetical:
            clinics.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }
}

extension VaultClinicTest {
    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return ([name, detail] + included).contains { $0.localizedCaseInsensitiveContains(query) }
    }
    func checkoutItem(type: VaultTestAvailability, clinic: VaultTestingClinic) -> BrightCheckoutItem {
        BrightCheckoutItem(
            title: name,
            subtitle: type.rawValue,
            systemImage: type.systemImage,
            detail: detail,
            priceText: priceText,
            currency: currency,
            fulfilment: type.fulfilment(at: clinic)
        )
    }
}
