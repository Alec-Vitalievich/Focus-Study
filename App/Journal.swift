import SwiftUI

struct Journal: View {
    @EnvironmentObject var studio: Studio
    @State private var tab = 0
    @State private var date = Date.now
    @State private var day: Date?
    @State private var editing: Entry?
    @State private var all = false
    @State private var adding = false
    private var month: Bool { tab == 1 }
    private var cal: Calendar { .current }
    private var report: Report { Report(studio.data.history, around: date, month: month) }
    private var title: String {
        if month { return date.formatted(.dateTime.month(.wide).year()) }
        let a = report.period.start, b = report.period.end - 1
        return a.formatted(.dateTime.month(.abbreviated).day()) + " – " + b.formatted(.dateTime.month(.abbreviated).day().year())
    }
    func move(_ step: Int) {
        date = cal.date(byAdding: month ? .month : .weekOfYear, value: step, to: report.period.start) ?? date
        (day, all) = (nil, false)
    }
    var body: some View {
        let summary = report
        let subjects = studio.data.subjects.sorted { summary.totals[$0.id, default: 0] > summary.totals[$1.id, default: 0] }
        Page(title: "Study journal", icon: "Journal") {
            PickerBar(labels: ["Week", "Month"], index: $tab)
                .onChange(of: tab) { _, _ in date = .now; day = nil; all = false }
            HStack {
                Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 44,height: 44).tile(radius: 22) }.accessibilityLabel("Previous period")
                Spacer()
                Text(title).font(.round(18,.heavy)).lineLimit(1).minimumScaleFactor(0.75)
                Spacer()
                Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 44,height: 44).tile(radius: 22) }
                    .accessibilityLabel("Next period").disabled(summary.period.contains(.now)).opacity(summary.period.contains(.now) ? 0.35 : 1)
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Total focus").foregroundStyle(Color.malt)
                        Text(timeText(summary.total)).font(.round(36,.heavy))
                    }
                    Spacer()
                    Sticker("book", 49)
                }
                Text(summary.sessions == 1 ? "1 study session" : "\(summary.sessions) study sessions").font(.round(15)).foregroundStyle(Color.malt)
                chart(summary).padding(.top, 14)
                if month {
                    HStack(spacing: 0) {
                        ForEach(summary.days.indices, id: \.self) { idx in
                            Color.clear.frame(maxWidth: .infinity).frame(height: 16)
                                .overlay {
                                    if idx == 0 || idx % 7 == 6 {
                                        Text("\(idx+1)").font(.round(13)).foregroundStyle(Color.malt).fixedSize()
                                    }
                                }
                        }
                    }
                }
                if summary.days.contains(where: { met($0) }) {
                    Label("Goal met", systemImage: "checkmark").font(.round(13)).foregroundStyle(Color.sea)
                        .accessibilityHidden(true)
                }
                if let day, let row = summary.days.first(where: { $0.date == day }) {
                    Text("\(day.formatted(.dateTime.month().day()))  ·  \(timeText(row.time))\(met(row) ? "  ·  Goal met" : "")").font(.round(15)).foregroundStyle(Color.rose)
                }
            }.padding(19).tile()
            sessions(summary)
            GoalCard()
            ExamCard()
            GiftCard()
            Text("By subject").font(.round(21,.heavy))
            if summary.total == 0 {
                Hint("No study time in this \(month ? "month" : "week"). Finish a focus session to fill in your chart.")
            }
            ForEach(subjects.filter { !$0.archived || summary.totals[$0.id] != nil }) { subject in
                let value = summary.totals[subject.id, default: 0]
                let color = Color(hex: subject.color)
                VStack(spacing: 9) {
                    HStack {
                        Circle().fill(color).frame(width: 13,height: 13)
                        Text(subject.name).lineLimit(2)
                        Spacer()
                        Text(timeText(value)).fixedSize().foregroundStyle(Color.malt)
                    }
                    GeometryReader { geo in
                        Capsule().fill(Color.edge.opacity(0.55)).overlay(alignment: .leading) {
                            Capsule().fill(color).frame(width: geo.size.width * value / max(1, summary.total))
                        }
                    }.frame(height: 9)
                }.padding(.vertical, 4)
            }
            HStack {
                Text("All time").font(.round(17,.heavy))
                Spacer()
                Text(timeText(studio.data.history.flatMap(\.spans).reduce(0) { $0 + $1.duration }))
            }.padding(16).tile()
        }
    }
    /// The chosen day’s sessions, or the latest ones. Tapping one corrects it.
    private func sessions(_ summary: Report) -> some View {
        let list = studio.data.sessions(in: day.map { cal.wholeDay($0) } ?? summary.period)
        return VStack(alignment: .leading, spacing: 4) {
            Text(day.map { "Sessions on " + $0.formatted(.dateTime.day().month()) } ?? "Sessions").font(.round(21, .heavy))
            if !list.isEmpty { Hint("Tap one to correct or delete it.") }
            ForEach(all ? list : Array(list.prefix(3))) { entry in
                let subject = studio.data.subjects.first { $0.id == entry.subject }
                Button { editing = entry } label: {
                    HStack(spacing: 10) {
                        Circle().fill(Color(hex: subject?.color ?? 0xA28CE2)).frame(width: 13, height: 13)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(subject?.name ?? "").lineLimit(2).multilineTextAlignment(.leading)
                            Text(entry.began).font(.round(14)).foregroundStyle(Color.malt)
                        }
                        Spacer()
                        Text(timeText(entry.length)).fixedSize()
                        Image(systemName: "chevron.right").font(.round(13, .heavy)).foregroundStyle(Color.malt)
                    }.frame(minHeight: 54)
                }.accessibilityIdentifier("session")
            }
            if list.count > 3 {
                Button(all ? "Show fewer" : "Show all \(list.count)") { all.toggle() }.foregroundStyle(Color.rose).frame(minHeight: 44)
            }
            Button("Add one I didn’t time") { adding = true }.foregroundStyle(Color.rose).frame(minHeight: 44).accessibilityIdentifier("addSession")
                .sheet(isPresented: $adding) { ForgottenSession(subject: studio.data.selected).presentationBackground(Color.paper) }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(19).tile()
            .sheet(item: $editing) { SessionPage(entry: $0).presentationBackground(Color.paper) }
    }
    private func met(_ row: (date: Date, time: Double)) -> Bool {
        Goal.isMet(row.time, studio.data.goal(on: row.date))
    }
    func chart(_ summary: Report) -> some View {
        let peak = max(60, summary.days.map(\.time).max() ?? 1)
        return HStack(alignment: .bottom, spacing: month ? 2 : 6) {
            ForEach(summary.days.indices, id: \.self) { idx in
                let row = summary.days[idx]
                let selected = row.date == day
                let height = max(4, row.time / peak * 100)
                let done = met(row)
                Button { day = selected ? nil : row.date } label: {
                    VStack(spacing: 6) {
                        Capsule().fill(row.time == 0 ? Color.edge : selected ? Color.rose : Color.coral)
                            .frame(maxWidth: month ? 9 : 22).frame(height: height)
                            .frame(maxWidth: .infinity, minHeight: 100, alignment: .bottom)
                        if !studio.data.goals.isEmpty {
                            Color.clear.frame(maxWidth: .infinity).frame(height: 11)
                                .overlay {
                                    if done {
                                        Image(systemName: "checkmark").font(.round(month ? 8 : 12, .heavy))
                                            .foregroundStyle(Color.sea).fixedSize()
                                            // VoiceOver reads a tick as “selected”.
                                            .accessibilityHidden(true)
                                    }
                                }
                        }
                        if !month {
                            Text(row.date.formatted(.dateTime.weekday(.narrow))).font(.round(13)).foregroundStyle(Color.malt)
                        }
                    }.contentShape(Rectangle())
                }.accessibilityLabel("\(row.date.formatted(date: .abbreviated, time: .omitted)), \(timeText(row.time))\(done ? ", goal met" : "")").accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

private extension Entry {
    var began: String { (spans.first?.start ?? .now).formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()) }
}

/// Puts a session right: the wrong task, a timer that was left running, or one that shouldn’t be there.
private struct SessionPage: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) private var dismiss
    let entry: Entry
    @State private var subject: UUID
    @State private var minutes: Int
    @State private var deleting = false
    private let most: Int
    init(entry: Entry) {
        self.entry = entry
        most = Int((entry.length + 0.001) / 60)
        _subject = State(initialValue: entry.subject)
        _minutes = State(initialValue: most)
    }
    private var changed: Bool { subject != entry.subject || minutes != most }
    var body: some View {
        Page(title: "Study session", icon: "book", unsaved: changed) {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.began).font(.round(18, .heavy))
                Text("\(timeText(entry.length)), \(coinText(entry.coins)) earned").foregroundStyle(Color.malt)
            }
            HStack {
                Text("Study task")
                Spacer()
                Picker("Study task", selection: $subject) {
                    ForEach(studio.data.subjects.filter { !$0.archived || $0.id == entry.subject }) { Text($0.name).tag($0.id) }
                }.labelsHidden().tint(.rose).accessibilityIdentifier("sessionTask")
            }.padding().tile()
            if most > 1 {
                Text("Length").font(.round(17))
                Picker("Length", selection: $minutes) {
                    ForEach(1...most, id: \.self) { Text($0 == 1 ? "1 minute" : "\($0) minutes").font(.round(19)).tag($0) }
                }.pickerStyle(.wheel).frame(height: 140).clipped()
                Hint("If the timer was left running, choose how long you really studied. The extra time comes off the end.")
            }
            Action(title: "Save changes", symbol: "checkmark") {
                studio.data.correct(entry.id, subject: subject, seconds: minutes == most ? nil : Double(minutes * 60))
                dismiss()
            }.disabled(!changed)
            Button("Delete session") { deleting = true }.foregroundStyle(Color.rose).frame(maxWidth: .infinity).frame(minHeight: 44)
            Hint("Your coins stay as they are. Your totals, daily goal and streak are counted again.")
        }
        .alert("Delete this session?", isPresented: $deleting) {
            Button("Delete", role: .destructive) {
                studio.data.deleteSession(entry.id)
                dismiss()
            }
            Button("Keep it", role: .cancel) {}
        } message: { Text("It comes out of your journal for good. You keep the coins.") }
    }
}

/// Study that happened without the timer.
private struct ForgottenSession: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State var subject: UUID
    @State private var start = Date(timeIntervalSinceReferenceDate: ((Date.now.timeIntervalSinceReferenceDate - 1800) / 60).rounded(.down) * 60)
    @State private var minutes = 25
    private var span: WorkSpan { WorkSpan(start: start, duration: Double(minutes * 60)) }
    var body: some View {
        let objection = studio.data.objection(to: span, at: .now)
        Page(title: "Add a session", icon: "book") {
            HStack {
                Text("Study task")
                Spacer()
                Picker("Study task", selection: $subject) {
                    ForEach(studio.data.subjects.filter { !$0.archived || $0.id == subject }) { Text($0.name).tag($0.id) }
                }.labelsHidden().tint(.rose)
            }.padding().tile()
            DatePicker("Started", selection: $start, in: ...Date.now).padding().tile()
            Text("Length").font(.round(17))
            Picker("Length", selection: $minutes) {
                ForEach(1...240, id: \.self) { Text($0 == 1 ? "1 minute" : "\($0) minutes").font(.round(19)).tag($0) }
            }.pickerStyle(.wheel).frame(height: 140).clipped()
            if let objection { Text(objection).foregroundStyle(Color.rose).fixedSize(horizontal: false, vertical: true) }
            Action(title: "Add to journal", symbol: "plus") {
                studio.data.addSession(span, subject: subject, at: .now)
                dismiss()
            }.disabled(objection != nil)
            Hint("It counts towards your totals, daily goal and streak. Only the timer earns coins.")
        }
    }
}

/// Presents for the best streak so far. Opened ones stay on the list with a tick.
private struct GiftCard: View {
    @EnvironmentObject var studio: Studio
    var body: some View {
        let streak = studio.data.streak(at: .now)
        let waiting = studio.data.waitingGifts(streak)
        VStack(alignment: .leading, spacing: 14) {
            Text("Streak gifts").font(.round(21, .heavy))
            Hint(studio.data.goals.isEmpty ? "Set a daily goal and meet it on days in a row to earn these." : "Meet your daily goal on days in a row. Your best streak counts, so a day off never takes a gift away.")
            ForEach(StreakGift.all, id: \.days) { gift in
                HStack(spacing: 12) {
                    picture(gift).frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(gift.name)
                        Text("\(gift.days) days in a row").font(.round(14)).foregroundStyle(Color.malt)
                    }
                    Spacer()
                    if studio.data.gifts.contains(gift.days) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.sea).accessibilityLabel("Opened")
                    } else if waiting.contains(gift) {
                        Button("Open") {
                            if studio.data.open(gift, streak: streak) { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                        }.font(.round(15, .heavy)).foregroundStyle(.white).padding(.horizontal, 16).frame(height: 36)
                            .background(Color.roseFill, in: Capsule()).frame(minHeight: 44)
                            .accessibilityLabel("Open \(gift.name)").accessibilityIdentifier("gift-\(gift.days)")
                    } else {
                        Image(systemName: "lock.fill").foregroundStyle(Color.malt.opacity(0.6)).accessibilityLabel("Not earned yet")
                    }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(19).tile()
    }
    @ViewBuilder private func picture(_ gift: StreakGift) -> some View {
        if let item = gift.item {
            if item.kind == .desktop { Sticker(item.id, 44) } else { Avatar(look: wearing(item), width: 46) }
        } else { Sticker("coin", 38) }
    }
    private func wearing(_ item: Item) -> Look {
        var look = studio.data.look
        if item.kind == .extra { look.extra = item } else { (look.outfit, look.dye) = (item, nil) }
        return look
    }
}

private struct ExamCard: View {
    @EnvironmentObject var studio: Studio
    @State private var open = false
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Exams and due dates").font(.round(21, .heavy))
            if let exam = studio.data.nextExam(at: .now) {
                HStack {
                    Text(exam.name).lineLimit(2)
                    Spacer()
                    Text(countdownText(exam.daysLeft(at: .now))).font(.round(16, .heavy)).foregroundStyle(Color.rose).fixedSize()
                }
            } else {
                Hint("Count down to an exam or something you have to hand in.")
            }
            Button(studio.data.exams.isEmpty ? "Add a date" : "See all dates") { open = true }.foregroundStyle(Color.rose).frame(minHeight: 44)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(19).tile()
            .sheet(isPresented: $open) { ExamsPage().presentationBackground(Color.paper) }
    }
}

private struct GoalCard: View {
    @EnvironmentObject var studio: Studio
    @State private var choosing = false
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Daily goal").font(.round(21, .heavy))
            if let today = studio.goalDay {
                progress(today)
                streaks(studio.data.streak(at: .now))
                if studio.data.dailyGoal != today.minutes {
                    Hint("Your \(goalText(studio.data.dailyGoal)) goal starts tomorrow.")
                }
            } else if !choosing {
                Hint("If you’d like something to aim for, pick an amount of focus time for each day.")
            }
            if choosing {
                choices
            } else {
                Button(studio.goalDay == nil ? "Set a daily goal" : "Change goal") {
                    withAnimation(.snappy(duration: 0.24)) { choosing = true }
                }.foregroundStyle(Color.rose).frame(minHeight: 44)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(19).tile()
    }
    private func progress(_ today: GoalDay) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Today").foregroundStyle(Color.malt)
                Spacer()
                if today.met { Label("Goal met", systemImage: "checkmark.circle.fill").foregroundStyle(Color.sea) }
            }
            Text(today.text).font(.round(24, .heavy)).accessibilityIdentifier("goal-today")
            GeometryReader { geo in
                Capsule().fill(Color.edge.opacity(0.55)).overlay(alignment: .leading) {
                    Capsule().fill(today.met ? Color.sea : Color.coral).frame(width: geo.size.width * today.fraction)
                }
            }.frame(height: 9).accessibilityHidden(true)
        }
    }
    private func streaks(_ streak: Streak) -> some View {
        HStack(spacing: 12) {
            days("Current streak", streak.current)
            days("Best streak", streak.best)
        }
    }
    private func days(_ title: String, _ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.round(15)).foregroundStyle(Color.malt)
            Text(count == 1 ? "1 day" : "\(count) days").font(.round(20, .heavy))
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
    private var choices: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 8) {
                ForEach(Goal.choices, id: \.self) { minutes in
                    let on = studio.data.dailyGoal == minutes
                    Button { choose(minutes) } label: {
                        Text(goalText(minutes)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 4)
                            .frame(maxWidth: .infinity).frame(height: 45).tile(on)
                    }.accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            HStack {
                if studio.data.dailyGoal > 0 {
                    Button("Turn off goal") { choose(0) }.foregroundStyle(Color.rose).frame(minHeight: 44)
                    Spacer()
                }
                Button("Cancel") { withAnimation(.snappy(duration: 0.24)) { choosing = false } }.frame(minHeight: 44)
            }
            Hint("Your goal counts from today, and earlier days keep the goal they had. If you’ve already met today’s goal, a higher one starts tomorrow. Days off are fine.")
        }
    }
    private func choose(_ minutes: Int) {
        withAnimation(.snappy(duration: 0.24)) {
            studio.data.setGoal(minutes, at: .now)
            choosing = false
        }
    }
}
