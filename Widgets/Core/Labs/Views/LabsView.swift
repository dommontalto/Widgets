//
//  LabsView.swift
//  Widgets
//

import SwiftUI

struct LabsView: View {
    private enum Page: Int, CaseIterable {
        case explore
        case orders

        var swipePage: SwipePage {
            switch self {
            case .explore: SwipePage(title: "Explore", systemImage: "hand.tap")
            case .orders: SwipePage(title: "My Orders", systemImage: "shippingbox")
            }
        }
    }

    @State private var selectedPage = 0
    @State private var kind = LabTestKind.panels
    @State private var categoryId: String?
    @State private var query = ""
    @State private var selectedTest: VaultClinicTest?

    private let clinic = VaultTestingClinic.demo[0]

    private var allTests: [VaultClinicTest] {
        clinic.tests + LabsDemo.individualTests
    }

    private var categories: [VaultTestCategory] {
        let ofKind = allTests.filter(kind.matches)
        return VaultTestCategory.all.filter { category in ofKind.contains { $0.categoryIds.contains(category.id) } }
    }

    private var tests: [VaultClinicTest] {
        allTests.filter { test in
            kind.matches(test) && (categoryId.map { test.categoryIds.contains($0) } ?? true) && test.matches(query)
        }
    }

    private var sectionTitle: String {
        guard let category = categories.first(where: { $0.id == categoryId }) else { return kind.title }
        return "\(category.name) \(kind.title)"
    }

    var body: some View {
        BrightSwipePageViewV5(
            pages: Page.allCases.map(\.swipePage),
            fakeLargeTitle: "Lab",
            hero: .lab,
            selectedIndex: $selectedPage
        ) { index in
            switch Page.allCases[index] {
            case .explore:
                catalogue
            case .orders:
                BrightPlaceholderViewV5(
                    systemImage: "shippingbox",
                    title: "No orders yet",
                    subtitle: "Tests you order will appear here."
                )
            }
        }
        .navigationDestination(item: $selectedTest) { test in
            VaultTestDetailView(test: test, clinic: clinic, isSheet: false, style: style(for: test)) { _ in
                selectedTest = nil
            }
        }
        .animation(.brightSnappy, value: kind)
        .animation(.brightSnappy, value: categoryId)
    }

    private var catalogue: some View {
        LazyVStack(alignment: .leading, spacing: .spacing3x) {
            BrightSearchBarV5(Constants.searchPlaceholder, text: $query)
                .padding(.horizontal, .spacing3x)

            filters

            BrightText(sectionTitle, size: .body1, color: .semiLightTextColor)
                .padding(.horizontal, .spacing4x)

            ForEach(tests) { test in
                LabPanelCard(test: test, style: style(for: test) ?? VaultTestCategory.all[0]) { selectedTest = test }
                    .padding(.horizontal, .spacing3x)
            }

            if tests.isEmpty, !query.isEmpty {
                BrightText(Constants.noResults, size: .body2, color: .semiLightTextColor)
                    .padding(.horizontal, .spacing4x)
            }
        }
        .padding(.top, .spacing2x)
        .padding(.bottom, .spacing10x)
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            BrightText(Constants.filtersTitle, size: .body1)
                .padding(.horizontal, .spacing4x)

            HStack(spacing: Constants.tagFade) {
                kindMenu

                HStack(spacing: .spacing0x) {
                    BrightEdgeV5(progress: 1, axis: .vertical)
                        .frame(height: .spacing3x)

                    categoryTags
                }
            }
            .padding(.leading, .spacing3x)
        }
        .onChange(of: kind) {
            guard let categoryId, !categories.contains(where: { $0.id == categoryId }) else { return }
            self.categoryId = nil
        }
    }

    private var categoryTags: some View {
        ScrollView(.horizontal) {
            HStack(spacing: .spacing1x) {
                BrightTagV5(title: Constants.allTitle, systemImage: Constants.allSymbol, isSelected: categoryId == nil) {
                    categoryId = nil
                }

                ForEach(categories) { category in
                    BrightTagV5(title: category.name, systemImage: category.systemImage, isSelected: categoryId == category.id) {
                        categoryId = category.id
                    }
                }
            }
            .padding(.trailing, .spacing3x)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.leading, Constants.tagFade, for: .scrollContent)
        .mask {
            HStack(spacing: .spacing0x) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                    .frame(width: Constants.tagFade)

                Color.black
            }
        }
    }

    private var kindMenu: some View {
        Menu {
            Picker(Constants.kindTitle, selection: $kind) {
                ForEach(LabTestKind.allCases) { kind in
                    Label(kind.title, systemImage: kind.systemImage).tag(kind)
                }
            }
            .pickerStyle(.inline)
        } label: {
            BrightPillButton(
                kind.title,
                systemImage: kind.systemImage,
                size: .body1,
                buttonSize: .small
            ) {}
        }
        .menuOrder(.fixed)
        .brightHapticV5(.light, trigger: kind)
    }

    private func style(for test: VaultClinicTest) -> VaultTestCategory? {
        test.categoryId.flatMap(VaultTestCategory.named)
    }

    private enum Constants {
        static let tagFade: CGFloat = .spacing2x
        static let searchPlaceholder = "Search tests or markers"
        static let noResults = "No tests match your search"
        static let filtersTitle = "Test Types"
        static let kindTitle = "Test type"
        static let allTitle = "All"
        static let allSymbol = "square.grid.2x2"
    }
}

private enum LabTestKind: CaseIterable, Identifiable {
    case panels
    case individual

    var id: Self { self }

    var title: String {
        switch self {
        case .panels: "Panels"
        case .individual: "Individual Tests"
        }
    }

    var systemImage: String {
        switch self {
        case .panels: "square.stack.3d.up"
        case .individual: "testtube.2"
        }
    }

    func matches(_ test: VaultClinicTest) -> Bool {
        switch self {
        case .panels: test.included.count > 1
        case .individual: test.included.count <= 1
        }
    }
}

#Preview {
    NavigationStack {
        LabsView()
    }
}
