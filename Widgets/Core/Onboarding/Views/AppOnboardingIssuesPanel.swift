//
//  AppOnboardingIssuesPanel.swift
//  Widgets
//

import SwiftUI

// Review notes floating over each step: what's no longer needed, bugs and copy to fix.
struct AppOnboardingIssuesPanel: View {
    let issues: [OnboardingIssue]
    @Binding var isExpanded: Bool

    private var notNeeded: Bool {
        issues.first?.kind == .notNeeded
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing0x) {
            Button {
                withAnimation(.brightSpring) { isExpanded.toggle() }
            } label: {
                HStack(spacing: .spacing1x) {
                    Image(systemName: notNeeded ? "minus.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(notNeeded ? Color.defaultOrange : Color.defaultYellow)
                    BrightText(summary, size: .body3, weight: .medium)
                        .monospacedDigit()
                    Spacer(minLength: .spacing1x)
                    Image(systemName: "chevron.down")
                        .font(.standard(size: .body4, weight: .medium))
                        .foregroundStyle(Color.lightTextColor)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.horizontal, .spacing2x)
                .frame(height: Constants.headerHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                ScrollView {
                    VStack(alignment: .leading, spacing: .spacing2x) {
                        ForEach(issues) { issue in
                            row(issue)
                        }
                    }
                    .padding(.horizontal, .spacing2x)
                    .padding(.bottom, .spacing2x)
                }
                .scrollIndicators(.hidden)
                .frame(maxHeight: Constants.listHeight)
                .fixedSize(horizontal: false, vertical: true)
                .transition(.opacity)
            }
        }
        .modifier(BrightGlassEffectV5(shape: .roundedRect))
        .brightHapticV5(.light, trigger: isExpanded)
    }

    private var summary: String {
        let stepIssues = issues.filter { $0.kind != .keep }.count
        return notNeeded ? "Not needed · \(stepIssues) issues" : "\(stepIssues) issues"
    }

    private func row(_ issue: OnboardingIssue) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing1x) {
            Image(systemName: issue.kind.systemImage)
                .font(.standard(size: .body4, weight: .medium))
                .foregroundStyle(issue.kind.color)
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(issue.kind.title, size: .body5, color: issue.kind.color, weight: .medium)
                BrightText(issue.text, size: .body4, color: .semiLightTextColor)
                    .lineSpacing(.lineSpacingMedium)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private enum Constants {
        static let headerHeight: CGFloat = 40
        static let listHeight: CGFloat = 360
    }
}

#Preview {
    AppOnboardingIssuesPanel(
        issues: AppOnboardingDemo.issues(for: .basicInfo) + AppOnboardingDemo.flowIssues,
        isExpanded: .constant(true)
    )
    .padding(.spacing3x)
}
