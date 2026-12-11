//
//  LighthouseDemoReplies.swift
//  Widgets
//

import Foundation

// What the demo engine says: a canned reply for each kind of question, and the settings, models,
// check-ins and past chats it starts with. Replies are the engine's JSON, blocks and all.
enum LighthouseDemoReplies {
    struct Step {
        let kind: String
        let label: String
        var tool: String?
        var detail: String?
        var duration: Duration = .milliseconds(700)
    }

    struct Reply {
        var steps: [Step] = []
        var text = ""
        var blocks: [[String: Any]] = []
        var claims: [String: Any] = [:]
        var title = "New chat"
        // A turn that fails with this message, to try Retry.
        var error: String?
        // The tool a confirmed card ran, and the confirmation it writes.
        var tool: String?
        var done: String?
    }

    static let defaultModel = "gpt-demo-fast"

    // The question picks the reply by its words; an answer to a choices box gets a follow-up.
    static func reply(to message: String, replyTo: String?, hasAttachments: Bool) -> Reply {
        if replyTo != nil { return choiceAnswer(message) }
        if hasAttachments { return photo }
        // Words, not substrings, so "heart rate" doesn't read as "ate".
        let words = message.lowercased().split { !$0.isLetter }
        func has(_ stems: String...) -> Bool { stems.contains { stem in words.contains { $0.hasPrefix(stem) } } }
        if has("fail", "error") { return failure }
        if has("recover", "train", "workout", "ready") { return recovery }
        if has("sleep", "slept", "night", "tired") { return sleep }
        if has("water", "drink", "hydrat") { return water }
        if has("weight", "weigh", "kg") { return weight }
        if has("ate", "eat", "log", "breakfast", "lunch", "dinner", "food", "meal") { return food }
        if has("step", "walk", "activity", "move") { return steps }
        if has("gene", "dna", "genome") { return genome }
        if has("focus", "today", "plan") { return focus }
        return general
    }

    // MARK: - Replies

    static var sleep: Reply {
        Reply(
            steps: [
                Step(kind: "context", label: "Reading your sleep", tool: "sleep_summary", detail: "Last night and the past 7 nights"),
                Step(kind: "compose", label: "Writing the answer"),
            ],
            text: """
            You slept **7h 12m** last night, about 25 minutes more than your weekly average.

            - **Deep sleep** came early, as it should, with 1h 24m in total.
            - You woke twice after 4 AM, which cut into your REM.
            - Your resting heart rate dipped to 52 BPM, a sign you were well rested.

            Getting to bed 30 minutes earlier would likely give you the extra REM.
            """,
            blocks: [
                chart(id: 1, tileKind: "sleep", style: "sleepStages", range: lastNight, data: sleepData, a11y: "Sleep stages last night"),
                suggestions(["How does this compare to last week?", "What affects my deep sleep?", "Set a bedtime reminder"]),
            ],
            claims: [
                "c1": claim("c1", 432, "min", "Time asleep", window: "Last night"),
                "c2": claim("c2", 52, "bpm", "Lowest resting heart rate", window: "Last night"),
            ],
            title: "Last night's sleep"
        )
    }

    static var recovery: Reply {
        Reply(
            steps: [
                Step(kind: "context", label: "Checking your recovery", tool: "recovery", detail: "HRV, resting heart rate and sleep"),
                Step(kind: "tool", label: "Looking at your training load", tool: "exercise_load"),
                Step(kind: "compose", label: "Writing the answer"),
            ],
            text: """
            You're **mostly recovered**. Your overnight vitals are all inside your normal range, and your HRV is \
            back up to 61 ms after Tuesday's long run.

            A moderate session is a good call today. I'd hold off on anything maximal until tomorrow.
            """,
            blocks: [
                chart(id: 1, tileKind: "sleep", style: "sleepVitals", range: lastNight, data: vitalsData, a11y: "Overnight vitals against their normal range"),
                [
                    "type": "choices",
                    "prompt": "What were you planning?",
                    "options": ["Strength", "Easy run", "Intervals", "Rest day"],
                    "mode": "single",
                ],
            ],
            claims: ["c1": claim("c1", 61, "ms", "Heart rate variability", window: "Last night")],
            title: "Ready to train?"
        )
    }

    static func choiceAnswer(_ answer: String) -> Reply {
        Reply(
            steps: [Step(kind: "compose", label: "Writing the answer", duration: .milliseconds(500))],
            text: """
            **\(answer)** works today. Keep it around 45 minutes and stay conversational for the first 10 to warm up.

            I'll check how you've recovered tomorrow morning.
            """,
            blocks: [suggestions(["Build me a session", "What should I eat before?"])],
            title: "Today's session"
        )
    }

    static var food: Reply {
        Reply(
            steps: [
                Step(kind: "tool", label: "Finding the foods", tool: "food_search", detail: "2 matches in the food database"),
                Step(kind: "compose", label: "Preparing the log"),
            ],
            text: "Here's what I'll log for breakfast. Check the portions, then tap **Log it**.",
            blocks: [
                [
                    "type": "card",
                    "card_type": "food_log",
                    "body": [
                        "meal_type": "breakfast",
                        "eaten_at_label": "Today, 8:05 AM",
                        "items": [
                            foodItem("Greek yoghurt", grams: 200, kcal: 194, protein: 20, carbs: 8, fat: 9),
                            foodItem("Blueberries", grams: 80, kcal: 46, protein: 0.6, carbs: 11.6, fat: 0.3),
                            foodItem("Granola", grams: 40, kcal: 188, protein: 4, carbs: 26, fat: 7.5, estimated: true),
                        ],
                        "totals": nutrition(kcal: 428, protein: 24.6, carbs: 45.6, fat: 16.8, estimated: true),
                    ],
                    "actions": [["label": "Log it", "style": "primary"]],
                ],
            ],
            title: "Breakfast log",
            tool: "log_food",
            done: "Logged breakfast: 428 Cal."
        )
    }

    static var water: Reply {
        Reply(
            steps: [Step(kind: "tool", label: "Reading today's water", tool: "water_today")],
            text: "You've had **1.4 L** so far, a bit behind your 2.5 L goal. Want me to add a glass now?",
            blocks: [
                chart(id: 1, tileKind: "water", style: "waterTank", range: today, data: waterData, a11y: "Water today: 1.4 of 2.5 litres"),
                [
                    "type": "card",
                    "card_type": "water_log",
                    "body": ["ml": 500, "at_label": "Now"],
                    "actions": [["label": "Add 500 mL", "style": "primary"]],
                ],
            ],
            title: "Water today",
            tool: "log_water",
            done: "Added 500 mL. You're at 1.9 L."
        )
    }

    static var weight: Reply {
        Reply(
            steps: [
                Step(kind: "context", label: "Reading your weigh-ins", tool: "weight_trend", detail: "8 weigh-ins over 8 weeks"),
                Step(kind: "compose", label: "Writing the answer"),
            ],
            text: """
            You're down **2.3 kg** over the last 8 weeks, about 0.3 kg a week. That's a steady, sustainable pace.

            The dip in week 5 lines up with the week you logged the most steps.
            """,
            blocks: [
                chart(id: 1, tileKind: "weight", style: "weightLine", range: weeks(8), data: weightData, a11y: "Weight over 8 weeks"),
                suggestions(["What's a healthy target?", "Log today's weight"]),
            ],
            title: "Weight trend"
        )
    }

    static var steps: Reply {
        Reply(
            steps: [Step(kind: "tool", label: "Counting your steps", tool: "activity_week", detail: "The past 7 days")],
            text: "You've averaged **8,640 steps** this week. Saturday's hike was your biggest day at 15,200.",
            blocks: [
                chart(id: 1, tileKind: "activity", style: "stepBars", range: weeks(1), data: stepsData, unit: "steps", a11y: "Steps each day this week"),
                suggestions(["How do I compare to others my age?", "Set a step goal"]),
            ],
            title: "Steps this week"
        )
    }

    static var genome: Reply {
        Reply(
            steps: [Step(kind: "gate", label: "Checking what I can read", duration: .milliseconds(500))],
            text: "",
            blocks: [
                [
                    "type": "notice",
                    "kind": "data_access",
                    "text": "Lighthouse asks before reading your genome. Allow it for this question, or every time?",
                    "next_steps": [
                        ["label": "Allow once", "prompt": "What do my genes say about caffeine?", "action": "allow_once", "category": "genome"],
                        ["label": "Always allow", "prompt": "What do my genes say about caffeine?", "action": "always_allow", "category": "genome"],
                    ],
                ],
            ],
            title: "Genome question"
        )
    }

    static var focus: Reply {
        Reply(
            steps: [
                Step(kind: "context", label: "Looking at today", tool: "daily_summary", detail: "Sleep, recovery, intake and plan"),
                Step(kind: "compose", label: "Writing the answer"),
            ],
            text: """
            Three things for today:

            1. **Protein.** You've been about 20 g under your target three days running. Add a portion at lunch.
            2. **Water.** Front-load it. You've been catching up after 6 PM, which is cutting into sleep.
            3. **Move.** An easy 30 minute walk keeps you on track for your weekly activity goal.
            """,
            blocks: [suggestions(["Log breakfast", "How much water have I had?", "Am I recovered enough to train?"])],
            title: "Today's focus"
        )
    }

    static var photo: Reply {
        Reply(
            steps: [
                Step(kind: "tool", label: "Looking at the photo", tool: "vision", duration: .milliseconds(1100)),
                Step(kind: "compose", label: "Writing the answer"),
            ],
            text: "That looks like a **chicken salad** with avocado and a light dressing, roughly 520 Cal and 38 g of protein. Want me to log it as lunch?",
            blocks: [suggestions(["Log it as lunch", "What's the protein breakdown?"])],
            title: "Photo of a meal"
        )
    }

    static var failure: Reply {
        Reply(
            steps: [Step(kind: "context", label: "Reading your data", duration: .milliseconds(900))],
            title: "Failed turn",
            error: "Lighthouse couldn't finish that answer. Try again."
        )
    }

    static var general: Reply {
        Reply(
            steps: [Step(kind: "compose", label: "Thinking it through", duration: .milliseconds(900))],
            text: """
            This is the demo engine, so I only know a few things. Try asking me:

            - How did I sleep last night?
            - Am I recovered enough to train?
            - Log my breakfast
            - How much water have I had?
            - What's my weight trend?
            - Ask about your genes to see a data access prompt, or say "fail" to see an error.
            """,
            blocks: [suggestions(["How did I sleep last night?", "Log my breakfast", "What should I focus on today?"])],
            title: "Demo chat"
        )
    }

    // MARK: - Blocks

    private static func suggestions(_ items: [String]) -> [String: Any] {
        ["type": "suggestions", "items": items]
    }

    private static func claim(_ id: String, _ value: Double, _ unit: String, _ label: String, window: String) -> [String: Any] {
        ["id": id, "value": value, "unit": unit, "label": label, "population": "user", "window": window, "source": "health"]
    }

    private static func chart(
        id: Int,
        tileKind: String,
        style: String,
        range: [String: Any],
        data: [String: Any],
        unit: String? = nil,
        a11y: String
    ) -> [String: Any] {
        [
            "type": "chart",
            "chart": id,
            "kind": tileKind,
            "tile_kind": tileKind,
            "style": style,
            "size": "medium",
            "range": range,
            "unit": unit as Any,
            "data": data,
            "claims": [],
            "source": ["metric": style, "as_of": Date.now.brightISOZoned],
            "tap": ["kind": "open"],
            "a11y": a11y,
        ]
    }

    private static func figure(_ value: Double, _ unit: String? = nil) -> [String: Any] {
        ["value": value, "unit": unit as Any]
    }

    private static func foodItem(_ name: String, grams: Double, kcal: Double, protein: Double, carbs: Double, fat: Double, estimated: Bool = false) -> [String: Any] {
        [
            "name": name,
            "quantity": grams,
            "unit": "g",
            "grams": grams,
            "source": estimated ? "estimate" : "food_db",
            "portion_source": estimated ? "estimated portion" : "weighed",
            "nutrition": nutrition(kcal: kcal, protein: protein, carbs: carbs, fat: fat, estimated: estimated),
        ]
    }

    private static func nutrition(kcal: Double, protein: Double, carbs: Double, fat: Double, estimated: Bool) -> [String: Any] {
        ["energy_kcal": kcal, "protein_g": protein, "carbs_g": carbs, "fat_g": fat, "includes_estimates": estimated]
    }

    // MARK: - Chart data

    private static var calendar: Calendar { .autoupdatingCurrent }
    private static var startOfToday: Date { calendar.startOfDay(for: .now) }

    private static func at(_ hour: Int, _ minute: Int, dayOffset: Int = 0) -> Date {
        let day = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday) ?? startOfToday
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    private static func range(_ type: String, _ start: Date, _ end: Date, _ label: String, inProgress: Bool = false) -> [String: Any] {
        [
            "type": type,
            "start": start.brightISOZoned,
            "end": end.brightISOZoned,
            "tz": TimeZone.current.identifier,
            "label": label,
            "in_progress": inProgress,
        ]
    }

    private static var lastNight: [String: Any] {
        range("night", at(22, 50, dayOffset: -1), at(6, 40), "Last night")
    }

    private static var today: [String: Any] {
        range("today", startOfToday, calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? .now, "Today", inProgress: true)
    }

    // Lighthouse's own cards in random order, for a first answer to show off.
    static func randomCards(_ count: Int) -> [[String: Any]] {
        func card(_ type: String, _ body: [String: Any], action: String? = nil) -> [String: Any] {
            var block: [String: Any] = ["type": "card", "card_type": type, "body": body]
            if let action { block["actions"] = [["label": action, "style": "primary"]] }
            return block
        }
        let tomorrow = (calendar.date(byAdding: .day, value: 1, to: .now) ?? .now).brightISOZoned
        let pool: [[String: Any]] = [
            card("food_log", [
                "meal_type": "breakfast",
                "eaten_at_label": "Today, 8:05 AM",
                "items": [
                    foodItem("Greek yoghurt", grams: 200, kcal: 194, protein: 20, carbs: 8, fat: 9),
                    foodItem("Blueberries", grams: 80, kcal: 46, protein: 0.6, carbs: 11.6, fat: 0.3),
                ],
                "totals": nutrition(kcal: 240, protein: 20.6, carbs: 19.6, fat: 9.3, estimated: false),
            ], action: "Log it"),
            card("water_log", ["ml": 500, "at_label": "Now"], action: "Add 500 mL"),
            card("weight_log", ["kg": 80.1, "entered": ["value": 80.1, "unit": "kg"], "at_label": "Today, 7:10 AM"], action: "Log weight"),
            card("activity_log", [
                "title": "Easy run", "intensity": "moderate", "duration_min": 32, "kcal": 310, "start_label": "Today, 6:45 AM",
            ], action: "Log activity"),
            card("undo", [
                "title": "Logged today",
                "entries": [["kind": "water", "label": "500 mL water"], ["kind": "food", "label": "Breakfast, 240 Cal"]],
                "until": tomorrow,
            ]),
            card("program", [
                "plan": [
                    "name": "Strength base",
                    "periods": [[
                        "name": "Build",
                        "blocks": [[
                            "name": "Foundation", "kind": "strength", "weeks": 4,
                            "days": [
                                ["day": "Mon", "sessions": [["title": "Lower body", "kind": "strength", "line": "Squat 4×6"]]],
                                ["day": "Wed", "sessions": [["title": "Upper body", "kind": "strength", "line": "Bench 4×6"]]],
                                ["day": "Fri", "sessions": [["title": "Full body", "kind": "strength", "line": "Deadlift 3×5"]]],
                            ],
                        ]],
                    ]],
                ],
                "start_date": startOfToday.brightDayKey,
                "rationale": "Three sessions a week fits around your runs.",
            ], action: "Start program"),
            card("checkin", [
                "title": "Morning sleep check",
                "topic_text": "How you slept and how rested you feel",
                "schedule": ["text": "Every day at 8 AM"],
                "next_run_text": "Tomorrow, 8:00 AM",
            ], action: "Create check-in"),
            card("document", [
                "lab_name": "Quest Diagnostics",
                "summary": "Most markers are in range. Vitamin D is a little low.",
                "markers": [
                    ["name": "Vitamin D", "value": 24, "unit": "ng/mL", "reference_text": "30–100", "status": "watch"],
                    ["name": "Ferritin", "value": 88, "unit": "ng/mL", "reference_text": "30–400", "status": "on_track"],
                    ["name": "HbA1c", "value": 5.2, "unit": "%", "reference_text": "Below 5.7", "status": "on_track"],
                ],
            ], action: "Save to Vault"),
            card("waypoint", [
                "title": "Reach 78 kg",
                "metric_label": "Weight",
                "direction": "down",
                "baseline": ["value": 80.1, "unit": "kg"],
                "target": ["value": 78, "unit": "kg"],
                "target_date_text": "By 1 March",
                "frequency_text": "Weekly check-ins",
            ], action: "Create waypoint"),
            card("adjustment", [
                "title": "Ease your weekly target",
                "waypoint_title": "Reach 78 kg",
                "current": 0.5,
                "proposed": 0.3,
                "unit": "kg a week",
                "change": "lower",
                "reason": "Your last three weeks averaged 0.3 kg, so a gentler pace keeps you on course.",
            ], action: "Update target"),
            card("memory", ["text": "You prefer training in the morning before work.", "dismiss_label": "Forget"], action: "Remember"),
            card("program_session", [
                "action": "move",
                "changes": [["name": "Lower body", "from": "Mon", "to": "Tue"]],
                "reason": "Monday's sleep was short, so the heavy session moves a day.",
            ], action: "Move session"),
        ]
        return Array(pool.shuffled().prefix(count))
    }

    private static func weeks(_ count: Int) -> [String: Any] {
        let start = calendar.date(byAdding: .day, value: -(count * 7 - 1), to: startOfToday) ?? startOfToday
        let end = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? .now
        return range(count == 1 ? "week" : "weeks", start, end, count == 1 ? "This week" : "Last \(count) weeks", inProgress: true)
    }

    private static var sleepData: [String: Any] {
        let stages: [(String, Int)] = [
            ("awake", 8), ("core", 35), ("deep", 50), ("core", 40), ("rem", 22), ("deep", 34), ("core", 48),
            ("rem", 30), ("awake", 6), ("core", 52), ("rem", 38), ("awake", 9), ("core", 40), ("rem", 28),
        ]
        var segments: [[String: Any]] = []
        var cursor = at(22, 50, dayOffset: -1)
        for (stage, minutes) in stages {
            let end = cursor.addingTimeInterval(TimeInterval(minutes * 60))
            segments.append(["stage": stage, "start": cursor.brightISOZoned, "end": end.brightISOZoned])
            cursor = end
        }
        return [
            "family": "sleep",
            "segments": segments,
            "asleep": figure(432, "min"),
            "in_bed": figure(470, "min"),
            "score": figure(84),
            "resting_hr": figure(52, "bpm"),
            "hrv": figure(61, "ms"),
        ]
    }

    private static var vitalsData: [String: Any] {
        func measure(_ key: String, _ value: Double, _ low: Double, _ high: Double, signed: Bool = false) -> [String: Any] {
            ["key": key, "value": figure(value), "band": ["low": low, "high": high], "signed": signed]
        }
        return [
            "family": "dottedRange",
            "measures": [
                measure("blood_oxygen", 97, 95, 99),
                measure("respiratory_rate", 14.2, 12.5, 16),
                measure("wrist_temp", 0.2, -0.5, 0.5, signed: true),
            ],
        ]
    }

    private static var waterData: [String: Any] {
        let drinks: [(Int, Int, Double)] = [(7, 30, 300), (9, 15, 250), (11, 40, 500), (13, 10, 350)]
        return [
            "family": "water",
            "drinks": drinks.map { ["t": at($0.0, $0.1).brightISOZoned, "ml": $0.2] },
            "total": figure(1400, "mL"),
            "goal": figure(2500, "mL"),
        ]
    }

    private static var weightData: [String: Any] {
        let values = [82.4, 82.1, 81.9, 81.6, 80.9, 80.8, 80.4, 80.1]
        let points = values.enumerated().map { index, value -> [String: Any] in
            let day = calendar.date(byAdding: .day, value: -(values.count - 1 - index) * 7, to: startOfToday) ?? startOfToday
            return ["date": day.brightDayKey, "value": value]
        }
        return [
            "family": "dottedLine",
            "points": points,
            "latest": figure(80.1, "kg"),
            "change": ["direction": "down", "figure": figure(2.3, "kg")],
            "per_week": ["direction": "down", "figure": figure(0.3, "kg")],
            "show_trend_line": true,
        ]
    }

    private static var stepsData: [String: Any] {
        let values: [Double] = [7200, 9400, 6100, 8800, 7300, 15200, 6480]
        let bars = values.enumerated().map { index, value -> [String: Any] in
            let day = calendar.date(byAdding: .day, value: index - (values.count - 1), to: startOfToday) ?? startOfToday
            return ["index": index, "start": day.brightISOZoned, "value": value, "segments": []]
        }
        return ["family": "bar", "slot": "day", "slot_count": values.count, "bars": bars, "headline": "average", "split": []]
    }

    // MARK: - Starting state

    static var settings: [String: Any] {
        [
            "default_whisper": false,
            "data_access": [
                "health": ["enabled": true, "needs_prompt": false],
                "nutrition": ["enabled": true, "needs_prompt": false],
                "vault": ["enabled": true, "needs_prompt": false],
                "genome": ["enabled": true, "needs_prompt": true],
            ],
            "mode": "adaptive",
            "byok_fallback": true,
            "usage": ["used": 34, "limit": 100, "plan": "plus", "resets_at": (calendar.date(byAdding: .day, value: 4, to: startOfToday) ?? .now).brightISOZoned],
            "features": [],
        ]
    }

    static var catalogue: [String: Any] {
        func model(_ id: String, _ tier: String, _ name: String, _ label: String) -> [String: Any] {
            ["id": id, "tier": tier, "name": name, "label": label, "offered_for_chat": true]
        }
        return [
            "version": 1,
            "default_model": defaultModel,
            "providers": [
                ["id": "openai", "label": "OpenAI", "models": [
                    model("gpt-demo-fast", "fast", "GPT Demo Fast", "Quick answers"),
                    model("gpt-demo-pro", "pro", "GPT Demo Pro", "Deeper reasoning"),
                ]],
                ["id": "gemini", "label": "Google", "models": [
                    model("gemini-demo-flash", "flash", "Flash", "Quick answers"),
                    model("gemini-demo-pro", "pro", "Pro", "Deeper reasoning"),
                ]],
                ["id": "claude", "label": "Anthropic", "models": [
                    model("claude-demo-sonnet", "sonnet", "Sonnet", "Balanced"),
                    model("claude-demo-opus", "opus", "Opus", "Deeper reasoning"),
                ]],
                ["id": "grok", "label": "xAI", "models": [
                    model("grok-demo-fast", "fast", "Grok Demo Fast", "Quick answers"),
                ]],
            ],
        ]
    }

    static func checkIn(id: String, title: String) -> [String: Any] {
        [
            "checkin_id": id,
            "title": title,
            "topic": ["categories": ["sleep"], "focus": NSNull()],
            "schedule": ["kind": "daily", "time": "08:00", "timezone": TimeZone.current.identifier, "text": "Every day at 8:00 AM"],
            "enabled": true,
        ]
    }

    static var checkIns: [[String: Any]] {
        var weekly = checkIn(id: "checkin-weekly", title: "Weekly review")
        weekly["topic"] = ["categories": ["health", "nutrition"], "focus": "How my week went"]
        weekly["schedule"] = ["kind": "weekly", "weekday": 6, "time": "18:00", "timezone": TimeZone.current.identifier, "text": "Sundays at 6:00 PM"]
        return [checkIn(id: "checkin-morning", title: "Morning sleep check"), weekly]
    }

    // Two earlier chats, one pinned, so the menu's history and search have something to show.
    static func seededThreads() -> [LighthouseDemoServer.Thread] {
        func thread(_ id: String, _ title: String, daysAgo: Int, pinned: Bool, question: String, answer: String) -> LighthouseDemoServer.Thread {
            let when = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
            return LighthouseDemoServer.Thread(
                id: id,
                title: title,
                pinned: pinned,
                lastActive: when,
                messages: [
                    ["id": "\(id)-q", "role": "user", "blocks": [["type": "text", "id": "\(id)-qb", "text": question]], "created_at": when.brightISOZoned],
                    ["id": "\(id)-a", "role": "assistant", "blocks": [["type": "text", "id": "\(id)-ab", "text": answer]], "created_at": when.brightISOZoned, "status": "complete"],
                ]
            )
        }
        return [
            thread("seed-protein", "Protein targets", daysAgo: 1, pinned: true,
                   question: "How much protein should I be eating?",
                   answer: "For your weight and training, aim for about **130 g a day**, spread across 3 or 4 meals."),
            thread("seed-sleep", "Sleep this week", daysAgo: 3, pinned: false,
                   question: "How was my sleep this week?",
                   answer: "You averaged **6h 58m**, with your best night on Saturday. Weeknights ran about 40 minutes shorter."),
        ]
    }
}
