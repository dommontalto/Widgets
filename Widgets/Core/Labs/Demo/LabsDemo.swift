//
//  LabsDemo.swift
//  Widgets
//

import Foundation

enum LabsDemo {
    // The demo clinic only sells panels, so these single-marker tests fill the Individual Tests side.
    static let individualTests: [VaultClinicTest] = [
        VaultClinicTest(
            id: "vitamin-d",
            name: "Vitamin D",
            detail: "Your vitamin D level, behind bone strength, immunity and mood through the darker months.",
            categoryIds: ["vitamins"],
            included: ["Vitamin D"],
            availability: [.inPerson, .atHomeKit],
            price: 39.99
        ),
        VaultClinicTest(
            id: "hba1c",
            name: "HbA1c",
            detail: "Your average blood sugar over the last three months, the main marker for metabolic health.",
            categoryIds: ["metabolic"],
            included: ["HbA1c"],
            availability: [.inPerson, .atHomeKit],
            price: 34.99
        ),
        VaultClinicTest(
            id: "apob",
            name: "ApoB",
            detail: "The count of cholesterol-carrying particles, a sharper read on heart risk than LDL alone.",
            categoryIds: ["heart"],
            included: ["ApoB"],
            availability: [.inPerson, .homeVisit],
            price: 49.99
        ),
        VaultClinicTest(
            id: "tsh",
            name: "TSH",
            detail: "A first check on your thyroid, which sets the pace for energy and metabolism.",
            categoryIds: ["hormones"],
            included: ["TSH"],
            availability: [.inPerson],
            price: 29.99
        ),
        VaultClinicTest(
            id: "ferritin",
            name: "Ferritin",
            detail: "Your iron stores, often low behind tiredness and slow recovery.",
            categoryIds: ["vitamins"],
            included: ["Ferritin"],
            availability: [.inPerson, .atHomeKit],
            price: 29.99
        ),
    ]
}
