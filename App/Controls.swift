import SwiftUI
import UniformTypeIdentifiers

struct DurationPage: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State private var minutes = 25
    var body: some View {
        let focus = studio.data.mode == .focus
        Page(title: focus ? "Focus time" : "Break time", icon: focus ? "book" : "cup") {
            HStack(spacing: 6) {
                ForEach(focus ? [15,25,45,60] : [5,10,15,20], id: \.self) { n in
                    Button { minutes = n } label: {
                        Text("\(n)m").frame(maxWidth: .infinity).frame(height: 45).tile(minutes == n)
                    }.accessibilityAddTraits(minutes == n ? .isSelected : [])
                }
            }
            Picker("Minutes", selection: $minutes) {
                ForEach(1...240, id: \.self) { n in
                    Text(n == 1 ? "1 minute" : "\(n) minutes").font(.round(21)).tag(n)
                }
            }.pickerStyle(.wheel).frame(height: 162).clipped()
            if focus {
                HStack {
                    Text("Session reward").foregroundStyle(Color.malt)
                    Spacer()
                    CoinCount(amount: minutes * 2)
                }.padding(.horizontal, 10)
            }
            Action(title: "Set timer", mint: !focus) {
                studio.data.minutes = minutes
                dismiss()
            }
        }.onAppear { minutes = studio.data.minutes }
    }
}

struct Subjects: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State private var draft = Subject(name: "", color: Subject.palette[0])
    @State private var editing = false
    @FocusState private var field: Bool
    var trimmed: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var duplicate: Bool {
        studio.data.subjects.contains { $0.id != draft.id && !$0.archived && $0.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame }
    }
    var index: Int? { studio.data.subjects.firstIndex { $0.id == draft.id } }
    var body: some View {
        Page(title: editing ? (index == nil ? "New task" : "Edit task") : "Study tasks", icon: "book") {
            if editing {
                Text("Task or subject").font(.round(17))
                TextField("e.g. Biology revision", text: $draft.name)
                    .focused($field).submitLabel(.done).padding().tile()
                    .onChange(of: draft.name) { _, s in draft.name = String(s.prefix(42)) }
                if duplicate { Text("That name is already in use.").foregroundStyle(Color.rose) }
                Text("Tag colour").font(.round(17))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                    ForEach(Subject.palette, id: \.self) { c in
                        Button { draft.color = c } label: {
                            Circle().fill(Color(hex: c)).frame(width: 44,height: 44)
                                .overlay { if draft.color == c { Image(systemName: "checkmark").foregroundStyle(.white) } }
                        }.accessibilityLabel(["Lavender","Pink","Mint","Blue","Apricot","Orchid","Lime","Teal"][Subject.palette.firstIndex(of: c)!])
                            .accessibilityAddTraits(c == draft.color ? .isSelected : [])
                    }
                }
                Text("Where to start next time").font(.round(17))
                TextField("e.g. Chapter 4, question 7", text: Binding(get: { draft.note ?? "" }, set: { draft.note = String($0.prefix(120)) }))
                    .submitLabel(.done).padding().tile()
                Action(title: "Save and select", symbol: "checkmark") {
                    draft.name = trimmed
                    let note = draft.note ?? ""
                    if let index { studio.data.subjects[index] = draft }
                    else { studio.data.subjects.append(draft) }
                    studio.data.setNote(note, for: draft.id)
                    studio.data.selected = draft.id
                    dismiss()
                }.disabled(trimmed.isEmpty || duplicate)
                if let index, studio.data.subjects.filter({ !$0.archived }).count > 1 {
                    Button("Archive task") {
                        studio.data.subjects[index].archived = true
                        if draft.id == studio.data.selected, let first = studio.data.subjects.first(where: { !$0.archived }) {
                            studio.data.selected = first.id
                        }
                        editing = false
                    }.foregroundStyle(Color.rose).padding(.vertical, 8)
                    Hint("Archived tasks stay in your journal.")
                }
                Button("Back to tasks") { editing = false }.padding(.vertical, 8)
            } else {
                ForEach(studio.data.subjects.filter { !$0.archived }) { item in
                    let on = item.id == studio.data.selected
                    HStack {
                        Button {
                            studio.data.selected = item.id
                            dismiss()
                        } label: {
                            HStack {
                                Circle().fill(Color(hex: item.color)).frame(width: 16,height: 16)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                    if let note = item.note { Text("Next: " + note).font(.round(14)).foregroundStyle(Color.malt).lineLimit(2) }
                                }.multilineTextAlignment(.leading)
                                Spacer()
                                if on { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.rose) }
                            }.padding(.vertical, 18)
                        }.accessibilityAddTraits(on ? .isSelected : [])
                        Button { draft = item; editing = true } label: {
                            Image(systemName: "pencil").foregroundStyle(Color.malt).frame(width: 44,height: 44)
                        }.accessibilityLabel("Edit \(item.name)")
                    }.padding(.leading, 16).padding(.trailing, 5).tile(on)
                }
                Action(title: "New task", symbol: "plus") {
                    draft = Subject(name: "", color: Subject.palette[studio.data.subjects.count % Subject.palette.count])
                    editing = true
                    field = true
                }
                if studio.data.subjects.contains(where: \.archived) {
                    DisclosureGroup("Archived") {
                        ForEach(studio.data.subjects.filter(\.archived)) { task in
                            HStack {
                                Text(task.name)
                                Spacer()
                                Button("Restore") {
                                    if let i = studio.data.subjects.firstIndex(where: { $0.id == task.id }) {
                                        var name = task.name
                                        while studio.data.subjects.contains(where: { !$0.archived && $0.name == name }) { name += " 2" }
                                        studio.data.subjects[i].name = name
                                        studio.data.subjects[i].archived = false
                                    }
                                }.foregroundStyle(Color.rose)
                            }.padding(.vertical, 9)
                        }
                    }
                }
            }
        }
    }
}

struct Reward: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    var body: some View {
        if let receipt = studio.receipt {
            let run = receipt.run
            // Rounds that stop during a break still have study to show.
            let focus = run.mode == .focus || receipt.studied > 0
            let full = run.earnedTime + 0.01 >= run.duration && (run.rounds.map { $0.number == $0.count } ?? true)
            let subject = studio.data.subjects.first { $0.id == run.subject }?.name ?? ""
            Page(title: focus ? (full ? "Great work!" : "Study saved") : "Break finished", icon: "petal") {
                VStack(spacing: 10) {
                    Sticker(focus ? "coin" : "cup", 81)
                    Text(focus ? "+\(coinText(receipt.coins))" : "Welcome back").font(.round(30, .heavy))
                    Text(focus ? "\(timeText(receipt.studied)) on \(subject)" : "\(timeText(run.earnedTime)) of rest")
                        .multilineTextAlignment(.center).foregroundStyle(Color.malt)
                    if let goal = receipt.goal {
                        Label("You met your \(goalText(goal)) goal for the day!", systemImage: "checkmark.circle.fill")
                            .multilineTextAlignment(.center).foregroundStyle(Color.sea)
                    }
                    if receipt.goal != nil && !studio.data.waitingGifts(studio.data.streak(at: .now)).isEmpty {
                        Label("A streak gift is waiting in your journal", systemImage: "gift.fill")
                            .multilineTextAlignment(.center).foregroundStyle(Color.rose)
                    }
                }.padding(.vertical, 12).frame(maxWidth: .infinity)
                if receipt.studied > 0 { NextStep(subject: run.subject) }
                Action(title: focus ? "Set up a break" : "Set up focus", symbol: focus ? "cup.and.saucer.fill" : "book.fill", mint: focus) {
                    studio.data.mode = focus ? .rest : .focus
                    dismiss()
                }
                Button("Done") { dismiss() }.frame(maxWidth: .infinity).frame(height: 42)
            }
        }
    }
}

/// A line to come back to. Your buddy says it when the next session on this task starts.
private struct NextStep: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.scenePhase) private var phase
    let subject: UUID
    @State private var note = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Where will you start next time?").font(.round(15)).foregroundStyle(Color.malt)
            TextField("e.g. Chapter 4, question 7", text: $note).submitLabel(.done).padding(.horizontal, 16).frame(height: 48).tile()
                .onChange(of: note) { _, text in note = String(text.prefix(120)) }.accessibilityIdentifier("nextStep")
        }
        .onAppear { note = studio.data.subjects.first { $0.id == subject }?.note ?? "" }
        // Saving writes the whole journal, so it waits until the line is finished, the page closes or the app does.
        .onSubmit(save).onDisappear(perform: save)
        .onChange(of: phase) { _, now in if now != .active { save() } }
    }
    private func save() { studio.data.setNote(note, for: subject) }
}

struct BackupFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    var profile: Profile
    init(_ profile: Profile) { self.profile = profile }
    init(configuration: ReadConfiguration) throws {
        profile = try Backup.read(configuration.file.regularFileContents ?? Data())
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try JSONEncoder().encode(Backup(profile: profile)))
    }
}

/// Changes show straight away, here and in the rest of the app.
struct LookChoices: View {
    private var text: Binding<Int> {
        Binding(get: { AppLook.Lettering.allCases.dropFirst().firstIndex(of: LookStore.shared.look.text).map { $0 - 1 } ?? 0 },
                set: { LookStore.shared.look.text = $0 == 0 ? .original : AppLook.Lettering.allCases[$0 + 1] })
    }
    private var size: Binding<Int> {
        Binding(get: { AppLook.Size.allCases.firstIndex(of: LookStore.shared.look.size) ?? 1 },
                set: { LookStore.shared.look.size = AppLook.Size.allCases[$0] })
    }
    var body: some View {
        let store = LookStore.shared
        Text("Colour").font(.round(20, .heavy))
        VStack(spacing: 16) {
            ThemeGrid(accent: 0xC4485D)
            Divider()
            ColorPicker("Choose my own colour", selection: .customLook, supportsOpacity: false)
        }.padding().tile()
        Hint("Shades are worked out for you, so words stay easy to read. The painted rooms keep their own colours.")
        // The app’s own lettering is the rounded one.
        Text("Font").font(.round(20, .heavy))
        PickerBar(labels: ["Rounded", "Plain", "Book"], index: text)
        Text("Text size").font(.round(20, .heavy))
        PickerBar(labels: AppLook.Size.allCases.map(\.rawValue), index: size)
        Hint("Standard follows the text size in your phone’s Settings app. The others go a little smaller or larger than that.")
        if store.look != AppLook() {
            Button("Back to the original look") { store.look = AppLook() }.foregroundStyle(Color.rose)
        }
    }
}

struct Preferences: View {
    @EnvironmentObject var studio: Studio
    @AppStorage(Appearance.setting) private var appearance = Appearance.automatic
    @AppStorage(LockTimer.setting) private var lockTimer = true
    @AppStorage(Studio.awakeSetting) private var awake = false
    @AppStorage(MusicBox.volumeSetting) private var musicVolume = MusicBox.usualVolume
    @AppStorage(Backdrop.volumeSetting) private var soundVolume = Backdrop.usualVolume
    @State private var quiet = false
    @State private var error = false
    @State private var exporting = false
    @State private var importing = false
    @State private var incoming: Profile?
    @State private var notice: String?
    private var appearanceIndex: Binding<Int> {
        Binding(get: { Appearance.allCases.firstIndex(of: appearance) ?? 0 }, set: { appearance = Appearance.allCases[$0] })
    }
    private func volume(_ name: String, _ level: Binding<Double>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "speaker.fill")
            Slider(value: level, in: 0.05...1).accessibilityLabel(name).accessibilityIdentifier(name)
            Image(systemName: "speaker.wave.3.fill")
        }.font(.round(14)).foregroundStyle(Color.malt)
    }
    private var reminderDays: some View {
        let cal = Calendar.current
        return HStack(spacing: 4) {
            ForEach((0..<7).map { (cal.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { day in
                let on = studio.data.reminderDays?.contains(day) ?? true
                Button { studio.data.toggleReminder(on: day) } label: {
                    Text(cal.veryShortStandaloneWeekdaySymbols[day - 1]).font(.snug(15, .heavy)).foregroundStyle(on ? Color.white : Color.malt)
                        .frame(width: 34, height: 34).background(on ? Color.seaFill : Color.edge.opacity(0.65), in: Circle())
                        .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }.accessibilityLabel(cal.standaloneWeekdaySymbols[day - 1]).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
    private var reminderTime: Binding<Date> {
        Binding(get: {
            let minutes = studio.data.reminder ?? 0
            return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        }, set: { time in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
            studio.data.reminder = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        })
    }
    var body: some View {
        Page(title: "Settings", icon: "petal") {
            VStack(spacing: 16) {
                Toggle("Ballet music", isOn: $studio.data.music)
                if studio.data.music && !Tune.all.isEmpty {
                    HStack {
                        Text("Play")
                        Spacer()
                        Picker("Play", selection: $studio.data.tune) {
                            Text("Everything, in turn").tag(String?.none)
                            ForEach(Tune.all) { Text($0.title).tag(String?.some($0.id)) }
                        }.labelsHidden().tint(.rose).accessibilityIdentifier("tune")
                    }
                    volume("Music volume", $musicVolume).onChange(of: musicVolume) { MusicBox.shared.matchVolume() }
                }
                Divider()
                HStack {
                    Text("Background sound")
                    Spacer()
                    Picker("Background sound", selection: $studio.data.sound) {
                        Text("None").tag(String?.none)
                        ForEach(Backdrop.Sound.allCases, id: \.self) { Text($0.title).tag(String?.some($0.rawValue)) }
                    }.labelsHidden().tint(.rose).accessibilityIdentifier("sound")
                }.onChange(of: studio.data.sound) { Backdrop.shared.sample() }
                if studio.data.sound != nil {
                    volume("Background sound volume", $soundVolume).onChange(of: soundVolume) { Backdrop.shared.sample() }
                    Hint("It plays while a timer runs and the app is open, with or without music.")
                }
                Divider()
                Toggle(studio.data.drifts.count > 1 ? "Floating scenery" : "Falling petals", isOn: $studio.data.petals)
                if studio.data.petals && studio.data.drifts.count > 1 {
                    HStack {
                        Text("What floats by")
                        Spacer()
                        Picker("What floats by", selection: $studio.data.drift) {
                            ForEach(studio.data.drifts, id: \.self) { Text($0.rawValue).tag($0) }
                        }.labelsHidden().tint(.rose).accessibilityIdentifier("drift")
                    }
                }
                Divider()
                Toggle("Timer notifications", isOn: Binding(get: { studio.data.alerts }, set: { enabled in
                    Task { @MainActor in
                        error = await !studio.setAlerts(enabled)
                    }
                }))
                Toggle("Study reminder", isOn: Binding(get: { studio.data.reminder != nil }, set: { wanted in
                    Task { @MainActor in error = await !studio.setReminder(wanted ? 17 * 60 : nil) }
                }))
                if studio.data.reminder != nil {
                    DatePicker("Remind me at", selection: reminderTime, displayedComponents: .hourAndMinute)
                    reminderDays
                    Hint("Only on days you haven’t studied yet. It stops after a week without opening the app.").frame(maxWidth: .infinity, alignment: .leading)
                }
                if error {
                    Hint("To get notifications, allow them for Benkyo Buddy in the Settings app.")
                    Button("Open Settings") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                }
                Divider()
                if LockTimer.supported {
                    Toggle("Timer on the Lock Screen", isOn: $lockTimer).onChange(of: lockTimer) { studio.showTimer() }
                    if lockTimer && !LockTimer.allowed {
                        Hint("To see it, allow Live Activities for Benkyo Buddy in the Settings app.")
                    }
                } else {
                    Hint("The Lock Screen timer needs Benkyo Buddy to be installed directly with its extension. It can’t show from inside LiveContainer.")
                }
                Divider()
                Toggle("Keep the screen on", isOn: $awake).onChange(of: awake) { studio.showTimer() }
                if awake { Hint("The screen stays on while a timer runs and the app is open. It uses more battery.") }
            }.padding().tile().tint(.seaFill)
            Button { quiet = true } label: {
                HStack(spacing: 11) {
                    Image(systemName: "moon.fill").foregroundStyle(Color.rose)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("A quiet phone")
                        Text("Silence other apps while you study").font(.round(14)).foregroundStyle(Color.malt)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.round(14, .heavy)).foregroundStyle(Color.malt)
                }.padding().tile()
            }.accessibilityIdentifier("quiet").sheet(isPresented: $quiet) { QuietPage().presentationBackground(Color.paper) }
            Group {
                Text("Appearance").font(.round(20, .heavy))
                PickerBar(labels: Appearance.allCases.map(\.rawValue), index: appearanceIndex)
                Hint("Automatic follows your device.")
            }
            LookChoices()
            Group {
                Text("Timer defaults").font(.round(20, .heavy))
                ForEach(Mode.allCases, id: \.self) { mode in
                    let focus = mode == .focus
                    Stepper(value: focus ? $studio.data.focusMinutes : $studio.data.breakMinutes, in: 1...240) {
                        Text("\(mode.rawValue)  ·  \(focus ? studio.data.focusMinutes : studio.data.breakMinutes) min")
                    }.padding().tile()
                }
            }
            Hint("Tap the timer digits to set an exact duration for your next session.")
            Text("How coins work").font(.round(20, .heavy))
            Hint("You start with 120 coins. Each minute of studying earns 2 coins. Partial coins carry over. Pauses and breaks don’t earn coins. Meeting your daily goal several days in a row earns gifts, which you open in the journal. Rounds earn the same as single sessions.")
            if !Tune.all.isEmpty {
                Text("Music and sound credits").font(.round(20, .heavy))
                Hint((Tune.all.map { "\($0.title), from \($0.ballet) by \($0.composer). \($0.credit)" } + [Backdrop.credits]).joined(separator: "\n\n"))
            }
            Text("Your data").font(.round(20, .heavy))
            Hint("Your room, tasks and study history are stored on this device.")
            VStack(alignment: .leading, spacing: 16) {
                Button { exporting = true } label: { Label("Save a backup", systemImage: "square.and.arrow.up") }
                Divider()
                Button { importing = true } label: { Label("Restore a backup", systemImage: "square.and.arrow.down") }
                    .disabled(studio.data.current != nil)
            }.frame(maxWidth: .infinity, alignment: .leading).padding().tile()
            VStack(alignment: .leading, spacing: 16) { AutoBackupRows(small: .round(14)) }.frame(maxWidth: .infinity, alignment: .leading).padding().tile()
            Hint("Automatic backups go to a folder you pick. A copy is saved when you leave the app, and the last 7 days are kept. Anyone who can open that folder can read them.")
            Hint(studio.data.current == nil ? "Use a backup to move your room, coins, tasks and journal to another device." : "Finish your session before restoring a backup.")
        }
        .task { if await studio.alertsBlocked() { error = true } }
        .fileExporter(isPresented: $exporting, document: BackupFile(studio.data), contentType: .json, defaultFilename: "Benkyo Buddy backup") { result in
            if case .failure(let problem) = result { notice = problem.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                incoming = try Backup.read(Data(contentsOf: url))
            } catch { notice = error.localizedDescription }
        }
        .alert("Replace everything on this device?", isPresented: Binding(get: { incoming != nil }, set: { if !$0 { incoming = nil } }), presenting: incoming) { profile in
            Button("Replace", role: .destructive) {
                do { try studio.restore(profile) } catch { notice = error.localizedDescription }
            }
            Button("Cancel", role: .cancel) {}
        } message: { profile in
            Text("The backup has \(coinText(profile.balance)) and \(profile.history.count) study \(profile.history.count == 1 ? "session" : "sessions"). It replaces your current room, coins, tasks and journal.")
        }
        .alert("Backup", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") { notice = nil }
        } message: { Text(notice ?? "") }
    }
}
