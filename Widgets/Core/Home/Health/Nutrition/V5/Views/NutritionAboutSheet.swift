//
//  NutritionAboutSheet.swift
//  Widgets
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

struct NutritionAboutSheet: View {
    var body: some View {
        BrightAboutSheetV5(
            title: "About Nutrition",
            systemImage: "fork.knife",
            tint: .defaultCyan,
            summary: String(localized: "Everything you eat and drink, measured against what you burn."),
            sections: Constants.sections
        )
    }

    private enum Constants {
        static let sections: [BrightAboutSectionV5] = [
            BrightAboutSectionV5(title: String(localized: "Overview"), systemImage: "fork.knife", tint: .defaultCyan, items: [
                BrightAboutItemV5(symbol: "fork.knife", title: String(localized: "What Nutrition does"), body: String(localized: "Nutrition brings everything you eat and drink into one place: energy, macros, vitamins, minerals, caffeine and alcohol. It compares what you take in with what you burn, so you can see whether you're under, on or over your target as the day goes on.")),
                BrightAboutItemV5(symbol: "arrow.triangle.2.circlepath", title: String(localized: "Where the numbers come from"), body: String(localized: "Meals you log in Bright, plus food data synced from Apple Health or a connected app. Energy burned comes from your Activity data.")),
                BrightAboutItemV5(symbol: "rectangle.split.3x1", title: String(localized: "Three tabs"), body: String(localized: "Summary is today at a glance. Data is every nutrient, hour by hour, for any day you pick. Insights is what Bright has learned from your eating over time.")),
                BrightAboutItemV5(symbol: "ellipsis.circle", title: String(localized: "The more menu"), body: String(localized: "The three dots at the top right share today's intake and macros, open this guide, or take you to Nutrition Settings.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Summary tab"), systemImage: "text.line.2.summary", tint: .defaultGreen, items: [
                BrightAboutItemV5(symbol: "gauge.with.dots.needle.33percent", title: String(localized: "Today"), body: String(localized: "Your intake so far against your target. The marker moves along three zones: below target, on target (your target plus any overflow you allow), and over. The line under the number tells you how much is remaining, that you're on target, or how far over you are. Tap it to open the full intake chart.")),
                BrightAboutItemV5(symbol: "scalemass", title: String(localized: "Intake balance"), body: String(localized: "Intake minus energy burned today. A negative number is a deficit, a positive one a surplus. It moves through the day as you eat and as you move, so an early deficit is normal.")),
                BrightAboutItemV5(symbol: "arrow.left.arrow.right", title: String(localized: "Comparison"), body: String(localized: "Today against yesterday, and each day of this week against the same day last week. Use the pill to switch between intake, carbs, fats and protein.")),
                BrightAboutItemV5(symbol: "chart.pie", title: String(localized: "Macro summary"), body: String(localized: "Today's split shows carbs, fats and protein in grams against the targets from your macro split. Top contributors names the food that added the most of each macro, and when you ate it.")),
                BrightAboutItemV5(symbol: "aqi.medium", title: String(localized: "Patterns"), body: String(localized: "The hours you usually eat, averaged over the past 14 days. Taller hours are when most of your intake lands.")),
                BrightAboutItemV5(symbol: "atom", title: String(localized: "Micros"), body: String(localized: "The vitamins and minerals you've pinned, each against its daily amount. Pick four. Choosing a fifth replaces the oldest pick.")),
                BrightAboutItemV5(symbol: "carrot", title: String(localized: "Meal logs"), body: String(localized: "Today's logged meals in order. Open the list to see them all, then tap a meal to check its breakdown, change the portion or time, or delete it.")),
                BrightAboutItemV5(symbol: "frying.pan", title: String(localized: "Recipes"), body: String(localized: "Three ideas picked for you. Tap one to see it and log a serving, or open Recipes to search by name or ingredient and browse everything.")),
                BrightAboutItemV5(symbol: "hand.draw", title: String(localized: "Make it yours"), body: String(localized: "Hold and drag any section to reorder the Summary. Pull down to refresh.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Data tab"), systemImage: "graph.2d", tint: .defaultBlue, items: [
                BrightAboutItemV5(symbol: "calendar", title: String(localized: "Day by day"), body: String(localized: "Pick any day on the calendar to see every nutrient hour by hour, grouped into Macros, Vitamins, Minerals and Synthetics.")),
                BrightAboutItemV5(symbol: "chart.bar", title: String(localized: "Intake view and Macro view"), body: String(localized: "Two ways of looking at the same energy. Intake view is total energy per hour. Macro view splits each bar into carbs, fats and protein so you can see what a meal was made of.")),
                BrightAboutItemV5(symbol: "chart.xyaxis.line", title: String(localized: "Opening a chart"), body: String(localized: "Tap any chart to see it over 1 day, 1 week, 1 month, 3 months or 1 year. Touch the chart to read a single bar.")),
                BrightAboutItemV5(symbol: "square.grid.2x2", title: String(localized: "Comparisons"), body: String(localized: "Under each chart, the total, average and peak for the day you opened, each with its change from the day before.")),
                BrightAboutItemV5(symbol: "cube", title: String(localized: "Data logs"), body: String(localized: "The entries behind the chart for the last 7 days. Open the list to scroll further back.")),
                BrightAboutItemV5(symbol: "arrow.up.arrow.down", title: String(localized: "Reordering"), body: String(localized: "Hold and drag a section or a chart to put the ones you care about first.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Insights tab"), systemImage: "sparkles", tint: .defaultPurple, items: [
                BrightAboutItemV5(symbol: "sparkles", title: String(localized: "What you'll see"), body: String(localized: "Patterns Bright finds in what you eat and how it lines up with your sleep, energy, recovery and training.")),
                BrightAboutItemV5(symbol: "clock.arrow.circlepath", title: String(localized: "Getting better insights"), body: String(localized: "Insights need history. Log every meal, including the small ones, for a couple of weeks and they become more specific to you.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "What's tracked"), systemImage: "list.bullet", tint: .defaultYellow, items: [
                BrightAboutItemV5(symbol: "flame", title: String(localized: "Energy"), body: String(localized: "The total energy in what you eat and drink, in Calories or kilojoules. Carbs and protein carry about 4 Cal per gram, fats about 9 and alcohol about 7.")),
                BrightAboutItemV5(symbol: "chart.pie.fill", title: String(localized: "Macros"), body: String(localized: "Carbs, fats and protein, in grams. Your targets for each come from your intake goal and the macro split you chose.")),
                BrightAboutItemV5(symbol: "sparkle", title: String(localized: "Vitamins"), body: String(localized: "A, B1, B2, B3, B5, B6, B7, B9, B12, C, D, E and K, in milligrams or micrograms.")),
                BrightAboutItemV5(symbol: "atom", title: String(localized: "Minerals"), body: String(localized: "Calcium, iron, magnesium, phosphorus, potassium, sodium, zinc, copper, manganese, selenium, iodine, chromium and molybdenum.")),
                BrightAboutItemV5(symbol: "cup.and.saucer", title: String(localized: "Synthetics"), body: String(localized: "Caffeine in milligrams and alcohol in grams. For these two the daily amount is a ceiling to stay under, not a goal to reach.")),
                BrightAboutItemV5(symbol: "target", title: String(localized: "Daily amounts"), body: String(localized: "Each vitamin and mineral is measured against a standard daily amount for adults. Set your own lower or upper limit in Micro Settings if yours is different.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Logging food"), systemImage: "plus.circle", tint: .defaultOrange, items: [
                BrightAboutItemV5(symbol: "text.bubble", title: String(localized: "Describe a meal"), body: String(localized: "Type or say what you ate to Lighthouse and Bright works out the foods and amounts. The more detail you give on portions, the closer the estimate.")),
                BrightAboutItemV5(symbol: "camera", title: String(localized: "Photo"), body: String(localized: "Take a picture of your plate and confirm what Bright recognises before it's logged.")),
                BrightAboutItemV5(symbol: "magnifyingglass", title: String(localized: "Search"), body: String(localized: "Look up a food by name. Add several results to your items and log them together as one meal.")),
                BrightAboutItemV5(symbol: "barcode.viewfinder", title: String(localized: "Scan a barcode"), body: String(localized: "Scan packaged food to pull in its label. If the code won't scan you can type it in, or take a photo of the food instead.")),
                BrightAboutItemV5(symbol: "bolt", title: String(localized: "Quick log"), body: String(localized: "Enter the energy and nutrients yourself when you already know them.")),
                BrightAboutItemV5(symbol: "star", title: String(localized: "Saved meals"), body: String(localized: "Turn on Save to my meals when you log something you eat often. Saved meals sit in Meals, sorted by most recent or most used, ready to log again.")),
                BrightAboutItemV5(symbol: "book", title: String(localized: "Recipes"), body: String(localized: "Build a recipe from ingredients and steps, or import one by pasting a link or scanning its text. Set how many it serves, then log the servings you ate.")),
                BrightAboutItemV5(symbol: "clock", title: String(localized: "Portions, type and time"), body: String(localized: "Every log has a portion size, a number of servings, a meal type and a time. The time decides which hour it lands in on your charts and patterns, so set it to when you actually ate.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Targets and settings"), systemImage: "target", tint: .defaultPink, items: [
                BrightAboutItemV5(symbol: "target", title: String(localized: "Intake goal"), body: String(localized: "Adjust to TDEE works your intake out from your total daily energy expenditure and keeps it up to date. Manually determine lets you set a fixed number instead.")),
                BrightAboutItemV5(symbol: "plus.forwardslash.minus", title: String(localized: "Overflow"), body: String(localized: "How far past your goal still counts as on target. You also choose whether going beyond that shows as good, neutral or a warning, which suits a bulk, maintenance or a cut.")),
                BrightAboutItemV5(symbol: "chart.pie", title: String(localized: "Macro split"), body: String(localized: "Pick Balanced, High protein, Low carb or Keto, or choose Custom and set your own percentages for carbs, fats and protein. They need to add up to 100. Gram targets are worked out from your intake goal.")),
                BrightAboutItemV5(symbol: "pin", title: String(localized: "Micros"), body: String(localized: "Choose which nutrients to pin to the Summary, and set a lower or upper limit for any of them. Leave a limit empty to remove it.")),
                BrightAboutItemV5(symbol: "leaf", title: String(localized: "Diet and allergens"), body: String(localized: "Set your diet and any allergens. Recipe ideas leave your allergens out. Foods that contain them are marked, never hidden.")),
                BrightAboutItemV5(symbol: "flame", title: String(localized: "Energy unit"), body: String(localized: "Switch between Calories and kilojoules. It applies across Bright.")),
            ]),
            BrightAboutSectionV5(title: String(localized: "Good to know"), systemImage: "info.circle", tint: .defaultSkyBlue, items: [
                BrightAboutItemV5(symbol: "ruler", title: String(localized: "Estimates"), body: String(localized: "Nutrient values are estimates from food databases and what you enter. Portion sizes are the biggest source of error, so weigh a few regular meals if you want tighter numbers.")),
                BrightAboutItemV5(symbol: "questionmark.circle", title: String(localized: "Missing micros"), body: String(localized: "Not every food lists every vitamin and mineral. A low reading can mean the data wasn't available, not that you ate none.")),
                BrightAboutItemV5(symbol: "checkmark.circle", title: String(localized: "Consistency beats precision"), body: String(localized: "Trends over weeks matter more than any one day. Logging roughly every day tells you more than logging perfectly now and then.")),
                BrightAboutItemV5(symbol: "cross.case", title: String(localized: "Not medical advice"), body: String(localized: "Daily amounts are general guidance for adults. Talk to a doctor or dietitian before making big changes to your diet.")),
            ]),
        ]
    }
}

#Preview {
    Color.defaultBackground
        .sheet(isPresented: .constant(true)) {
            NutritionAboutSheet()
        }
}
