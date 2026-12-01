//
//  ActivityAboutSheet.swift
//  Widgets
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

struct ActivityAboutSheet: View {
    var body: some View {
        BrightAboutSheetV5(
            title: "About Activity",
            systemImage: "flame.fill",
            tint: .defaultOrange,
            summary: String(localized: "The energy you burn and how much you move, every day."),
            sections: Constants.sections
        )
    }

    private enum Constants {
        static let sections: [BrightAboutSectionV5] = [
            BrightAboutSectionV5(title: String(localized: "Overview"), systemImage: "flame", tint: .defaultOrange, items: [
                BrightAboutItemV5(symbol: "figure.walk", title: String(localized: "What Activity does"), body: String(localized: "Activity shows the energy you burn and how much you move: at rest, through the day and in training. It tells you how today compares with your goal, with yesterday and with last week.")),
                BrightAboutItemV5(symbol: "applewatch", title: String(localized: "Where the numbers come from"), body: String(localized: "Your watch or wearable and Apple Health, plus the strength and cardio sessions you record in Bright. Wearing your device all day gives the most complete picture.")),
                BrightAboutItemV5(symbol: "rectangle.split.3x1", title: String(localized: "Three tabs"), body: String(localized: "Summary is today at a glance. Data is every metric, hour by hour, for any day you pick. Insights is what Bright has learned from how you move over time.")),
                BrightAboutItemV5(symbol: "ellipsis.circle", title: String(localized: "The more menu"), body: String(localized: "The three dots at the top right open this guide or take you to Activity Settings.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Summary tab"), systemImage: "text.line.2.summary", tint: .defaultGreen, items: [
                BrightAboutItemV5(symbol: "flame.fill", title: String(localized: "Move Goal"), body: String(localized: "Active energy burned today against the goal you set. The marker moves along three zones: getting started, closing in on your goal, and past it. The line under the number tells you how much is left to go, or that the goal is reached. Tap it to see your move history over a week, a month, 3 months or a year.")),
                BrightAboutItemV5(symbol: "arrow.left.arrow.right", title: String(localized: "Comparison"), body: String(localized: "Today against yesterday, and each day of this week against the same day last week. Use the pill to switch between Total Energy, Active Energy, Exercise Energy, Resting Energy, Steps and Cardio Load.")),
                BrightAboutItemV5(symbol: "aqi.medium", title: String(localized: "Patterns"), body: String(localized: "The hours you usually burn the most energy and take the most steps, averaged over recent weeks. Taller hours are when you tend to be most active.")),
                BrightAboutItemV5(symbol: "cube", title: String(localized: "TDEE breakdown"), body: String(localized: "Today's split divides the energy you've burned into BMR, Exercise and Non Exercise, with each one's share of the total. Below it, today's exercise and movement lists the sessions and steps that added to it.")),
                BrightAboutItemV5(symbol: "hand.draw", title: String(localized: "Make it yours"), body: String(localized: "Hold and drag any section to reorder the Summary. Pull down to refresh.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Data tab"), systemImage: "graph.2d", tint: .defaultBlue, items: [
                BrightAboutItemV5(symbol: "calendar", title: String(localized: "Day by day"), body: String(localized: "Pick any day on the calendar to see each metric hour by hour. Today's charts also show yesterday's total for a quick comparison.")),
                BrightAboutItemV5(symbol: "chart.xyaxis.line", title: String(localized: "Opening a chart"), body: String(localized: "Tap any chart to see it over 1 day, 1 week, 1 month, 3 months or 1 year. Total Energy splits each bar into resting and active. Touch the chart to read a single bar.")),
                BrightAboutItemV5(symbol: "square.grid.2x2", title: String(localized: "Comparisons"), body: String(localized: "Under each chart, tiles for the day's total, average and peak, each with its change from the day before. Tap a tile to draw it over the day's chart, and tap it again to remove it.")),
                BrightAboutItemV5(symbol: "list.bullet", title: String(localized: "Data logs"), body: String(localized: "The readings behind the chart for the last 7 days. Open the list to scroll further back.")),
                BrightAboutItemV5(symbol: "arrow.up.arrow.down", title: String(localized: "Reordering"), body: String(localized: "Hold and drag a chart to put the ones you care about first.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Insights tab"), systemImage: "sparkles", tint: .defaultPurple, items: [
                BrightAboutItemV5(symbol: "sparkles", title: String(localized: "What you'll see"), body: String(localized: "Patterns Bright finds in how you move and how it lines up with your sleep, recovery, nutrition and training.")),
                BrightAboutItemV5(symbol: "clock.arrow.circlepath", title: String(localized: "Getting better insights"), body: String(localized: "Insights need history. Wear your device consistently for a couple of weeks and they become more specific to you.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "What's tracked"), systemImage: "list.bullet", tint: .defaultYellow, items: [
                BrightAboutItemV5(symbol: "flame.fill", title: String(localized: "Total Energy"), body: String(localized: "Everything you burn in a day: Resting Energy plus Active Energy.")),
                BrightAboutItemV5(symbol: "bed.double", title: String(localized: "Resting Energy"), body: String(localized: "What your body uses just to keep running: breathing, circulation, keeping warm. It's usually the largest part of your day and changes little from one day to the next.")),
                BrightAboutItemV5(symbol: "figure.walk", title: String(localized: "Active Energy"), body: String(localized: "What you burn by moving, on top of resting. Walking, housework, taking the stairs and training all count. This is what your Move Goal measures.")),
                BrightAboutItemV5(symbol: "figure.run", title: String(localized: "Exercise Energy"), body: String(localized: "The part of your Active Energy burned during recorded strength and cardio sessions.")),
                BrightAboutItemV5(symbol: "shoeprints.fill", title: String(localized: "Steps"), body: String(localized: "Steps counted by your phone and watch across the day.")),
                BrightAboutItemV5(symbol: "heart.badge.bolt.fill", title: String(localized: "Cardio Load"), body: String(localized: "A score for how much work your cardio training asked of your body that day. Longer and harder sessions score higher.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "TDEE"), systemImage: "cube", tint: .defaultCyan, items: [
                BrightAboutItemV5(symbol: "sum", title: String(localized: "What it is"), body: String(localized: "Total daily energy expenditure: the energy you burn in a full day. It's the number Nutrition uses when your intake goal is set to adjust to TDEE.")),
                BrightAboutItemV5(symbol: "chart.pie", title: String(localized: "BMR, Exercise and Non Exercise"), body: String(localized: "BMR is the energy you burn at rest. Exercise is your recorded sessions. Non Exercise is all the other movement in your day, like steps and chores.")),
                BrightAboutItemV5(symbol: "wand.and.stars", title: String(localized: "Smart dynamic"), body: String(localized: "Works your TDEE out from the food you log and how your body weight changes over time. It's the most accurate method. It needs 7 to 12 days of consistent intake and weight logging, including at least two weigh-ins.")),
                BrightAboutItemV5(symbol: "applewatch", title: String(localized: "Wearable"), body: String(localized: "Works your TDEE out from your wearable's data. It needs 7 to 14 days of consistent wear.")),
                BrightAboutItemV5(symbol: "hourglass", title: String(localized: "Calibration"), body: String(localized: "While Bright is still collecting days, the breakdown shows how far along you are. It's usable once the minimum is reached and keeps improving until it's fully calibrated.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Goals and settings"), systemImage: "target", tint: .defaultPink, items: [
                BrightAboutItemV5(symbol: "target", title: String(localized: "Move goal"), body: String(localized: "Set the Active Energy you want to reach each day. Turn Show move goal off to hide it from the Summary.")),
                BrightAboutItemV5(symbol: "function", title: String(localized: "TDEE Calculation"), body: String(localized: "Choose between Smart dynamic and Wearable, and see how many days are left before your TDEE is ready.")),
                BrightAboutItemV5(symbol: "flame", title: String(localized: "Energy unit"), body: String(localized: "Switch between Calories and kilojoules. It applies across Bright.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Good to know"), systemImage: "info.circle", tint: .defaultSkyBlue, items: [
                BrightAboutItemV5(symbol: "ruler", title: String(localized: "Estimates"), body: String(localized: "Energy burned is estimated from your heart rate, movement, age, height and weight. Devices differ, so compare your own days with each other, not with someone else's numbers.")),
                BrightAboutItemV5(symbol: "bolt.slash", title: String(localized: "Gaps in the day"), body: String(localized: "Hours when your device was off your wrist or charging show little or no active energy, which lowers that day's totals.")),
                BrightAboutItemV5(symbol: "arrow.triangle.2.circlepath", title: String(localized: "Syncing"), body: String(localized: "Data from your watch can take a while to reach your phone. Pull down to refresh if today looks behind.")),
                BrightAboutItemV5(symbol: "cross.case", title: String(localized: "Not medical advice"), body: String(localized: "Activity is general guidance. Talk to a doctor before starting a new training plan if you have a health condition.")),
            ]),
        ]
    }
}

#Preview {
    Color.defaultBackground
        .sheet(isPresented: .constant(true)) {
            ActivityAboutSheet()
        }
}
