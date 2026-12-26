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
                    CoinCount(amount: minutes * (studio.data.blocking ? 3 : 2))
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
                Text("Tag color").font(.round(17))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                    ForEach(Subject.palette, id: \.self) { c in
                        Button { draft.color = c } label: {
                            Circle().fill(Color(hex: c)).frame(width: 44,height: 44)
                                .overlay { if draft.color == c { Image(systemName: "checkmark").foregroundStyle(.white) } }
                        }.accessibilityLabel(["Lavender","Pink","Mint","Blue","Apricot","Orchid","Lime","Teal"][Subject.palette.firstIndex(of: c)!])
                            .accessibilityAddTraits(c == draft.color ? .isSelected : [])
                    }
                }
                Action(title: "Save and select", symbol: "checkmark") {
                    draft.name = trimmed
                    if let index { studio.data.subjects[index] = draft }
                    else { studio.data.subjects.append(draft) }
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
                                Text(item.name).multilineTextAlignment(.leading)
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
            let focus = run.mode == .focus
            let full = run.earnedTime + 0.01 >= run.duration
            Page(title: focus ? (full ? "Great work!" : "Study saved") : "Break finished", icon: "petal") {
                VStack(spacing: 10) {
                    Sticker(focus ? "coin" : "cup", 81)
                    Text(focus ? "+\(coinText(receipt.coins))" : "Welcome back").font(.round(30, .heavy))
                    Text(focus ? "\(timeText(run.earnedTime)) on \(studio.data.subject.name)" : "\(timeText(run.earnedTime)) of rest")
                        .multilineTextAlignment(.center).foregroundStyle(Color.malt)
                    if let goal = receipt.goal {
                        Label("You met your \(goalText(goal)) goal for the day!", systemImage: "checkmark.circle.fill")
                            .multilineTextAlignment(.center).foregroundStyle(Color.sea)
                    }
                    if receipt.goal != nil && !studio.data.waitingGifts(studio.data.streak(at: .now)).isEmpty {
                        Label("A streak gift is waiting in your journal", systemImage: "gift.fill")
                            .multilineTextAlignment(.center).foregroundStyle(Color.rose)
                    }
                    if run.protected { Label("App block bonus included", systemImage: "shield.fill").foregroundStyle(Color.sea) }
                }.padding(.vertical, 12).frame(maxWidth: .infinity)
                Action(title: focus ? "Set up a break" : "Set up focus", symbol: focus ? "cup.and.saucer.fill" : "book.fill", mint: focus) {
                    studio.data.mode = focus ? .rest : .focus
                    dismiss()
                }
                Button("Done") { dismiss() }.frame(maxWidth: .infinity).frame(height: 42)
            }
        }
    }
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
            ThemeGrid(accent: 0xCF5569)
            Divider()
            ColorPicker("Choose my own colour", selection: .customLook, supportsOpacity: false)
        }.padding().tile()
        Hint("Shades are worked out for you, so words stay easy to read. The painted rooms keep their own colours.")
        // The app’s own lettering is the rounded one.
        Text("Font").font(.round(20, .heavy))
        PickerBar(labels: ["Rounded", "Plain", "Book"], index: text)
        Text("Text size").font(.round(20, .heavy))
        PickerBar(labels: AppLook.Size.allCases.map(\.rawValue), index: size)
        if store.look != AppLook() {
            Button("Back to the original look") { store.look = AppLook() }.foregroundStyle(Color.rose)
        }
    }
}

struct Preferences: View {
    @EnvironmentObject var studio: Studio
    @AppStorage(Appearance.setting) private var appearance = Appearance.automatic
    @AppStorage(LockTimer.setting) private var lockTimer = true
    @State private var error = false
    @State private var exporting = false
    @State private var importing = false
    @State private var incoming: Profile?
    @State private var notice: String?
    private var appearanceIndex: Binding<Int> {
        Binding(get: { Appearance.allCases.firstIndex(of: appearance) ?? 0 }, set: { appearance = Appearance.allCases[$0] })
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
                if error {
                    Hint("Allow notifications for Benkyo Buddy in Settings to hear when a session ends in the background.")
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
            }.padding().tile().tint(.seaFill)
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
            Hint("You start with 120 coins. Each minute of studying earns 2 coins\(Edition.community ? "" : ", or 3 with app block"). Partial coins carry over. Pauses and breaks don’t earn coins. Meeting your daily goal several days in a row earns gifts, which you open in the journal.")
            if !Tune.all.isEmpty {
                Text("Music credits").font(.round(20, .heavy))
                Hint(Tune.all.map { "\($0.title), from \($0.ballet) by \($0.composer). \($0.credit)" }.joined(separator: "\n\n"))
            }
            Text("Your data").font(.round(20, .heavy))
            Hint("Your room, tasks and study history are stored on this device.\(Edition.community ? "" : " Only friends you share with on iCloud can see your profile, study totals and current study room and finish time. Your task names and Screen Time selections stay private.")")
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
