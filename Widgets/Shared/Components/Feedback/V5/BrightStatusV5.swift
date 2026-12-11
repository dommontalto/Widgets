//
//  BrightStatusV5.swift
//  Widgets
//
//  Created by Gangajaliya Sandeep on 21/5/2024.
//  Copyright © 2024 Bryan Jordan. All rights reserved.
//
import SwiftUI

struct BrightStatusV5: View {
    enum Scale {
        case standard
        case score
        case fatigue
    }

    let status: String?
    var scale: Scale = .standard

    private var text: String {
        (status ?? "").uppercased()
    }

    private var sentenceCase: String {
        text.prefix(1) + text.dropFirst().lowercased()
    }

    private var isNumber: Bool {
        Double(text) != nil || text == "--"
    }

    var body: some View {
        if !text.isEmpty {
            if let mark {
                HStack(spacing: .spacing05x) {
                    BrightText(mark.label, size: .body1)
                    Image(systemName: mark.symbol)
                        .resizable()
                        .scaledToFit()
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.defaultBlack, mark.color)
                        .frame(width: .spacing3x, height: .spacing3x)
                }
            } else {
                BrightText(text, size: isNumber ? .heading : .body3, color: color)
                    .padding(.spacing1x)
                    .padding(.vertical, isNumber ? -.spacing05x : .zero)
                    .overlay(shape.stroke(color.opacity(.veryLowOpacity), lineWidth: 1))
            }
        }
    }

    private var mark: (label: String, symbol: String, color: Color)? {
        switch scale {
        case .standard: standardMark
        case .score: scoreMark
        case .fatigue: fatigueMark
        }
    }

    private var scoreMark: (label: String, symbol: String, color: Color)? {
        switch text {
        case "EXCELLENT": (sentenceCase, "checkmark.circle.fill", .defaultGreen)
        case "GOOD": (sentenceCase, "checkmark.circle.fill", .defaultCyan)
        case "MODERATE": (sentenceCase, "exclamationmark.triangle.fill", .defaultYellow)
        case "LOW": (sentenceCase, "exclamationmark.triangle.fill", .defaultRed)
        default: nil
        }
    }

    private var fatigueMark: (label: String, symbol: String, color: Color)? {
        switch text {
        case "LOW": (sentenceCase, "checkmark.circle.fill", .defaultGreen)
        case "MODERATE": (sentenceCase, "arrow.up.circle.fill", .defaultCyan)
        case "HIGH": (sentenceCase, "exclamationmark.triangle.fill", .defaultYellow)
        case "VERY HIGH": ("Very High", "exclamationmark.triangle.fill", .defaultRed)
        default: nil
        }
    }

    private var standardMark: (label: String, symbol: String, color: Color)? {
        switch text {
        case "NORMAL", "OPTIMAL":
            ("Normal", "checkmark.circle.fill", .defaultGreen)
        case "IN PROGRESS", "ACTIVE":
            (sentenceCase, "checkmark.circle.fill", .defaultGreen)
        case "BELOW NORMAL", "SUB-OPTIMAL":
            ("Below Normal", "arrow.down.circle.fill", .defaultCyan)
        case "ABOVE NORMAL":
            ("Above Normal", "arrow.up.circle.fill", .defaultCyan)
        case "LOW", "HIGH", "LOWER", "HIGHER":
            (sentenceCase, "exclamationmark.triangle.fill", .defaultYellow)
        default:
            nil
        }
    }

    private var shape: AnyShape {
        isNumber
            ? AnyShape(RoundedRectangle(cornerRadius: .squareCornerRadius))
            : AnyShape(Capsule())
    }

    private var rpe: Int? {
        guard text.hasPrefix("RPE ") else { return nil }
        return Int(text.dropFirst(4))
    }

    private var zone: Int? {
        guard text.hasPrefix("ZONE ") else { return nil }
        return Int(text.dropFirst(5))
    }

    private static func rampColor(_ step: Int) -> Color {
        switch step {
        case ...1: .defaultCyan
        case 2: .defaultGreen
        case 3: .defaultYellow
        case 4: .defaultOrange
        default: .defaultRed
        }
    }

    var color: Color {
        if let rpe { return Self.rampColor((rpe + 1) / 2) }
        if let zone { return Self.rampColor(zone) }

        return switch text {
        case "NORMAL", "OPTIMAL", "IN PROGRESS", "ACTIVE":
            Color.defaultGreen
        case "BELOW NORMAL", "ABOVE NORMAL", "SUB-OPTIMAL":
            Color.defaultCyan
        case "LOW", "HIGH", "LOWER", "HIGHER":
            Color.defaultYellow
        case "ANIMATION":
            Color.defaultCyan
        case "SAMPLE":
            Color.defaultYellow
        default:
            Color.lightTextColor
        }
    }
}

#Preview {
    VStack(alignment: .trailing, spacing: .spacing2x) {
        ForEach(["Normal", "Active", "In progress", "Below Normal", "Above Normal", "Low", "High", "Zone 2", "RPE 8", "Sample", "72"], id: \.self) { status in
            BrightStatusV5(status: status)
        }
        ForEach(["Excellent", "Good", "Moderate", "Low"], id: \.self) { status in
            BrightStatusV5(status: status, scale: .score)
        }
        ForEach(["Low", "Moderate", "High", "Very High"], id: \.self) { status in
            BrightStatusV5(status: status, scale: .fatigue)
        }
    }
}
