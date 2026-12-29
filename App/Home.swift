import SwiftUI
import Combine

@main struct PetalStudyApp: App {
    @UIApplicationDelegateAdaptor(PetalDelegate.self) private var delegate
    @StateObject private var studio = Studio.shared
    @AppStorage(Appearance.setting) private var appearance = Appearance.automatic
    #if DEBUG
    init() {
        // Previews and UI tests always start with the original look.
        if let value = ProcessInfo.processInfo.environment["PETAL_PREVIEW"], !value.isEmpty {
            UserDefaults.standard.removeObject(forKey: Appearance.setting)
            LookStore.shared.look = AppLook()
        }
    }
    #endif
    var body: some Scene {
        WindowGroup {
            Dressed(appearance: appearance) { Home() }
                .environmentObject(studio).environmentObject(studio.friends)
                .modifier(AutoBackups(worthKeeping: studio.worthBackingUp))
        }
    }
}

struct Home: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.scenePhase) private var phase
    private let ticks = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            let safe = geo.safeAreaInsets
            let w = geo.size.width, displayHeight = geo.size.height + safe.top + safe.bottom
            let wide = w >= 710 && w > displayHeight * 1.1
            let h = max(wide ? 556 : 640, displayHeight)
            let tablet = w >= 600
            let small = h < 755 || w < 360
            let nav = (small ? 67.0 : tablet ? 91 : 76) + max(safe.bottom - 4, 8)
            // A small strip while the timer runs, so the room and your buddy get the rest of the screen.
            let running = studio.data.current != nil
            let tray = (running ? (small ? 98.0 : tablet ? 124 : 112) : small ? 283 : tablet ? 367 : 323) + nav
            ScrollView(.vertical) {
            ZStack(alignment: .top) {
                Color.paper
                if wide {
                    let size = min(490, max(345, w * 0.41))
                    HStack(spacing: 0) {
                        stage(top: safe.top, inset: max(19, w * 0.026))
                            .frame(width: w - size)
                        VStack(spacing: 0) {
                            HStack {
                                Sticker("petal", 39)
                                Text("Benkyo Buddy").font(.round(29, .heavy))
                            }.padding(.top, safe.top + 31)
                            Spacer()
                            TimerTray(compact: h < 660, big: h >= 660)
                                .frame(height: max(296, min(440, h * 0.55)))
                            Spacer()
                            Dock(small: false).frame(height: nav).padding(.bottom, safe.bottom)
                        }.frame(width: size).background(Color.paper)
                    }
                } else {
                    let height = h - tray
                    stage(top: safe.top, inset: tablet ? 32 : 16, bottom: 34)
                        .frame(width: w, height: height + 34)
                    VStack(spacing: 0) {
                        Group {
                            if running { SessionStrip(compact: small) } else { TimerTray(compact: small, big: tablet) }
                        }.transition(.opacity)
                            .frame(maxWidth: tablet ? 510 : 456).frame(height: tray - nav)
                        Dock(small: small).frame(height: small ? 67 : tablet ? 91 : 76)
                        Spacer(minLength: 0)
                    }
                    .frame(width: w, height: tray)
                    .background(Color.paper, in: UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34))
                    .background(alignment: .top) {
                        UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34).fill(Color.rim)
                            .offset(y: -2).shadow(color: Color.shade.opacity(0.16), radius: 8, y: -3)
                    }
                    .offset(y: height)
                }
            }
            .animation(.smooth(duration: 0.5), value: running)
            .frame(width: w, height: h)
            }.scrollDisabled(h <= displayHeight + 1).scrollIndicators(.hidden).ignoresSafeArea().modifier(ClearTop())
        }
        .font(.round(16)).foregroundStyle(Color.cocoa).tint(.rose).buttonStyle(Bounce())
        .onReceive(ticks) { _ in if phase == .active { studio.check() } }
        .onChange(of: phase, initial: true) { _, value in
            if value == .active { studio.foreground() }
        }
        .onReceive(InvitationCenter.shared.$invitation) { metadata in
            if metadata != nil { studio.panel = .friends }
        }
        .sheet(item: $studio.panel, onDismiss: { studio.sheetClosed() }) { page in
            destination(page).presentationDetents([page == .reward ? .height(rewardHeight) : page.height, .large])
                .presentationBackground(Color.paper)
        }
        .alert("Benkyo Buddy", isPresented: Binding(get: { studio.message != nil }, set: { if !$0 { studio.message = nil } })) {
            Button("OK") { studio.message = nil }
        } message: { Text(studio.message ?? "") }
        .alert("Get a notification when time’s up?", isPresented: $studio.offeringAlerts) {
            Button("Not now", role: .cancel) {}
            Button("Notify me") {
                Task {
                    if await !studio.setAlerts(true) {
                        studio.message = "Notifications are off for Benkyo Buddy. You can allow them in the Settings app."
                    }
                }
            }
        } message: { Text("Your timer has started. Benkyo Buddy can let you know when it ends, even if your phone is locked.") }
    }

    private var rewardHeight: CGFloat {
        guard let receipt = studio.receipt else { return 450 }
        return 450 + (receipt.studied > 0 ? 98 : 0) + (receipt.goal != nil ? 75 : 0)
    }
    @ViewBuilder func destination(_ page: Panel) -> some View {
        switch page {
        case .avatar: Wardrobe()
        case .settings: Preferences()
        case .decor: Decorator()
        case .shop: Shop()
        case .treats: Shop(tab: 4)
        case .town: Town()
        case .tasks: Subjects()
        case .journal: Journal()
        case .duration: DurationPage()
        case .friends: FriendsPage()
        case .blocking: BlockingPage()
        case .reward: Reward()
        case .exams: ExamsPage()
        case .quiet: QuietPage()
        }
    }

    func stage(top: CGFloat, inset: CGFloat, bottom: CGFloat = 0) -> some View {
        ZStack {
            Room(data: studio.data, top: top + 50, bottom: bottom + 52,
                 sit: { seat in withAnimation(.snappy) { studio.data.seats[studio.data.place.rawValue] = seat } }, music: { studio.data.music.toggle() })
            // Keeps the clock readable over the painting.
            LinearGradient(colors: [.paper.opacity(0.85), .paper.opacity(0.6), .paper.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: top + 16).frame(maxHeight: .infinity, alignment: .top).allowsHitTesting(false)
            VStack {
                HStack(spacing: 10) {
                    Button { studio.panel = .avatar } label: {
                        Avatar(look: studio.data.look, width: 60).offset(y: 6)
                            .frame(width: 46, height: 46)
                            .background(Color(light: 0xFFE1E1, dark: 0xBC9088)).clipShape(Circle())
                            .overlay(Circle().strokeBorder(Color.rim, lineWidth: 3))
                            .shadow(color: .shade.opacity(0.28), radius: 2, y: 3)
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "pencil").font(.round(11, .heavy)).foregroundStyle(.white)
                                    .frame(width: 17, height: 17).background(Color.roseFill, in: Circle())
                                    .overlay(Circle().strokeBorder(Color.rim, lineWidth: 1)).offset(x: 1, y: 1)
                            }
                    }.accessibilityLabel("Edit my character")
                    Button { studio.panel = .shop } label: {
                        CoinCount(amount: studio.data.balance, size: 17)
                            .padding(.horizontal, 12).frame(height: 38).floating().frame(height: 44)
                    }.accessibilityLabel("\(coinText(studio.data.balance)). Open shop")
                    Spacer()
                    RoundButton(label: studio.data.music ? "Mute music" : "Play music", symbol: "music.note", active: studio.data.music) {
                        studio.data.music.toggle()
                    }.overlay(alignment: .bottomTrailing) {
                        if studio.data.music { Circle().fill(Color.sea).frame(width: 11,height: 11).allowsHitTesting(false) }
                    }
                    RoundButton(label: "Settings", symbol: "gearshape.fill") { studio.panel = .settings }
                }
                let exam = studio.data.nextExam(at: .now)
                if studio.goalDay != nil || exam != nil {
                    HStack(spacing: 8) {
                        if let today = studio.goalDay { GoalPill(today: today) { studio.panel = .journal }.fixedSize() }
                        if let exam { ExamPill(exam: exam) { studio.panel = .exams } }
                        Spacer(minLength: 0)
                    }
                }
                Spacer()
                HStack {
                    Button { studio.panel = .town } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.and.ellipse").foregroundStyle(Color.rose)
                            Text(studio.data.place.title).lineLimit(1).minimumScaleFactor(0.8)
                            Image(systemName: "map.fill").font(.round(12, .heavy)).foregroundStyle(Color.malt)
                        }.font(.round(15, .heavy)).padding(.horizontal, 14).frame(height: 39).floating().frame(height: 44)
                    }.accessibilityLabel("Location, \(studio.data.place.title)")
                    Spacer()
                    if studio.data.place == .bedroom {
                        RoundButton(label: "Decorate room", symbol: "sofa.fill", size: 43) { studio.panel = .decor }
                    }
                }
            }
            .padding(.horizontal, inset).padding(.top, top + 7).padding(.bottom, bottom + 12)
        }
    }
}

/// iOS 26 blurs whatever scrolls under the status bar, which would smudge the painted room.
private struct ClearTop: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) { content.scrollEdgeEffectHidden(true, for: .all) } else { content }
    }
}

private struct GoalPill: View {
    let today: GoalDay
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if today.met {
                    Image(systemName: "checkmark.circle.fill").font(.round(15, .heavy)).foregroundStyle(Color.sea)
                    Text("Goal met")
                } else {
                    Circle().stroke(Color.edge, lineWidth: 3)
                        .overlay {
                            Circle().trim(from: 0, to: today.fraction)
                                .stroke(Color.rose, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }.frame(width: 13, height: 13)
                    Text(today.text)
                }
            }.font(.round(13, .heavy)).lineLimit(1).padding(.horizontal, 11).frame(height: 30).floating().frame(height: 44)
        }.accessibilityLabel(today.met ? "Daily goal met, \(timeText(today.seconds)) today. Open journal" : "Daily goal, \(today.text) today. Open journal")
            .accessibilityIdentifier("goal")
    }
}

/// The running timer in one line, with the room above it.
private struct SessionStrip: View {
    @EnvironmentObject private var studio: Studio
    @State private var askStop = false
    let compact: Bool
    private var focus: Bool { studio.data.mode == .focus }
    var body: some View {
        // The timer can end while this fades out.
        if let run = studio.data.current { strip(run) } else { Color.clear }
    }
    private func strip(_ run: Run) -> some View {
        let paused = run.started == nil
        return TimelineView(.periodic(from: .now, by: 0.5)) { tick in
            let left = run.remaining(tick.date)
            VStack(spacing: compact ? 7 : 10) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 5) {
                            Sticker(focus ? "book" : "cup", 19)
                            Text(paused ? "Paused" : focus ? "Focusing" : "On a break").font(.round(14, .heavy))
                        }
                        Text(clockText(left)).font(.round(compact ? 37 : 42, .heavy)).monospacedDigit().tracking(-1.2)
                            .accessibilityLabel("\(clockText(left)) remaining").accessibilityIdentifier("time")
                    }.fixedSize()
                    Spacer(minLength: 4)
                    details(run, tick.date)
                    if !focus && run.rounds != nil { SkipBreak(size: 44) { studio.skipBreak() } }
                    Button { studio.togglePause() } label: {
                        Image(systemName: paused ? "play.fill" : "pause.fill").font(.round(20, .heavy)).foregroundStyle(.white)
                            .frame(width: 50, height: 50).background(focus ? Color.roseFill : Color.seaFill, in: Circle())
                    }.accessibilityLabel(paused ? "Resume" : "Pause")
                    Button { askStop = true } label: {
                        Image(systemName: "stop.fill").font(.round(16)).frame(width: 44, height: 44).tile(radius: 22)
                    }.accessibilityLabel("End session")
                }.lineLimit(1)
                RunBar(run: run, left: left, height: 6)
            }
        }.padding(.horizontal, 22).padding(.top, compact ? 10 : 14)
            .alert("End this session?", isPresented: $askStop) {
                Button("Keep going", role: .cancel) {}
                Button("End session", role: .destructive) { studio.finish() }
            } message: { Text(focus ? "Your study time and earned coins will be saved." : "You can start another timer whenever you like.") }
    }
    @ViewBuilder private func details(_ run: Run, _ now: Date) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            if let partner = run.companion { Text("with \(partner)").font(.round(13)).foregroundStyle(Color.malt) }
            if focus {
                HStack(spacing: 5) {
                    if run.protected { Image(systemName: "shield.fill").font(.round(13)).foregroundStyle(Color.sea).accessibilityLabel("App block bonus") }
                    CoinCount(amount: studio.data.coinsWithRounds(run, at: now), size: 15).accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(coinText(studio.data.coinsWithRounds(run, at: now))) earned")
                }
                HStack(spacing: 5) {
                    Circle().fill(Color(hex: studio.data.subject.color)).frame(width: 9, height: 9)
                    Text(studio.data.subject.name).font(.round(13)).minimumScaleFactor(0.8)
                }.foregroundStyle(Color.malt)
            } else if let treat = studio.data.treat { Sticker(treat.id, 34) }
        }.padding(.trailing, 2)
    }
}

/// How far the timer is. Rounds have a piece each, and during a break only the finished ones are filled.
private struct RunBar: View {
    let run: Run
    let left: TimeInterval
    let height: CGFloat
    private func filled(_ n: Int) -> Double {
        let part = 1 - left / run.duration
        guard let rounds = run.rounds else { return part }
        if n < rounds.number || (n == rounds.number && run.mode == .rest) { return 1 }
        return n == rounds.number ? part : 0
    }
    var body: some View {
        HStack(spacing: 5) {
            ForEach(1...(run.rounds?.count ?? 1), id: \.self) { n in
                GeometryReader { geometry in
                    Capsule().fill(Color.edge.opacity(0.65)).overlay(alignment: .leading) {
                        if filled(n) > 0 || run.rounds == nil {
                            Capsule().fill(run.mode == .focus ? Color.coral : Color.sea).frame(width: max(height, geometry.size.width * filled(n)))
                        }
                    }
                }
            }
        }.frame(height: height).accessibilityElement(children: .ignore)
            .accessibilityLabel(run.rounds.map { "Round \($0.number) of \($0.count)" } ?? "Progress").accessibilityIdentifier("rounds")
            .accessibilityHidden(run.rounds == nil)
    }
}

private struct SkipBreak: View {
    let size: CGFloat
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "forward.end.fill").font(.round(16)).foregroundStyle(Color.sea).frame(width: size, height: size).tile(radius: size / 2)
        }.accessibilityLabel("Skip break")
    }
}

private struct TimerTray: View {
    @EnvironmentObject private var studio: Studio
    @State private var askStop = false
    let compact: Bool
    let big: Bool
    var data: Profile { studio.data }
    var run: Run? { data.current }
    var focus: Bool { data.mode == .focus }
    var setLabel: String { "Set \(data.mode.rawValue.lowercased()) time, \(data.minutes) \(data.minutes == 1 ? "minute" : "minutes")" }
    var body: some View {
        VStack(spacing: 0) {
            if let run {
                HStack(spacing: 8) {
                    Sticker(focus ? "book" : "cup")
                    Text(run.started == nil ? "Paused" : (focus ? "Focusing" : "On a break")).font(.round(18, .heavy))
                    if let partner = run.companion { Text("with \(partner)").font(.round(15)).lineLimit(1) }
                }.padding(.horizontal, 20).frame(height: compact ? 39 : 46)
                    .background(focus ? Color.blush : Color(light: 0xDEF1E7, dark: 0x26443A), in: Capsule())
            } else {
                HStack(spacing: 5) {
                    ForEach(Mode.allCases, id: \.self) { mode in
                        let on = data.mode == mode
                        Button {
                            withAnimation(.snappy(duration: 0.24)) { studio.data.mode = mode }
                        } label: {
                            HStack(spacing: 7) {
                                Sticker(mode == .focus ? "book" : "cup", 23)
                                Text(mode.rawValue).font(.round(17, on ? .heavy : .bold))
                                    .foregroundStyle(on ? Color.cocoa : Color.malt)
                            }
                            .frame(maxWidth: .infinity).frame(height: compact ? 35 : 40)
                            .background(on ? (focus ? Color(light: 0xFFCFD2, dark: 0x6B3A40) : Color(light: 0xBFE5D1, dark: 0x31594C)) : .clear, in: Capsule())
                        }.accessibilityAddTraits(on ? .isSelected : [])
                    }
                }.padding(4).frame(maxWidth: big ? 314 : 270)
                    .background(Color(light: 0xF7EBDD, dark: 0x35261F), in: Capsule())
            }
            Spacer(minLength: 1)
            HStack(spacing: compact ? 8 : 13) {
                stepper(-1)
                TimelineView(.periodic(from: .now, by: 0.5)) { tick in
                    let seconds = run?.remaining(tick.date) ?? Double(data.minutes * 60)
                    Button { studio.panel = .duration } label: {
                        Text(clockText(seconds)).font(.round(big ? 88 : compact ? 63 : 76, .heavy))
                            .monospacedDigit().tracking(-2.4)
                            .lineLimit(1).minimumScaleFactor(0.68)
                            .foregroundStyle(Color.cocoa)
                            .frame(maxWidth: big ? 264 : compact ? 197 : 228)
                    }.accessibilityLabel(run == nil ? setLabel : "\(clockText(seconds)) remaining")
                        .disabled(run != nil).accessibilityIdentifier("time")
                }
                stepper(1)
            }
            Spacer(minLength: 1)
            if let run {
                progress(run)
            } else if focus {
                HStack(spacing: 10) {
                    Button { studio.panel = .tasks } label: {
                        HStack(spacing: 8) {
                            Circle().fill(Color(hex: data.subject.color)).frame(width: 12, height: 12)
                            Text(data.subject.name).lineLimit(1)
                            if run == nil { Image(systemName: "chevron.down").font(.round(11,.heavy)) }
                        }
                        .padding(.horizontal, 16).frame(height: compact ? 39 : 43).tile(radius: 25)
                    }.disabled(run != nil).accessibilityIdentifier("subject")
                    rounds
                    if !Edition.community {
                        Button { studio.panel = .blocking } label: {
                            HStack(spacing: 7) {
                                Image(systemName: data.blocking ? "shield.fill" : "shield.lefthalf.filled")
                                    .foregroundStyle(data.blocking ? Color.sea : Color.malt)
                                Text("App block")
                                Capsule().fill(data.blocking ? Color.seaFill : Color(light: 0xDDCDC0, dark: 0x826C60)).frame(width: 31, height: 19)
                                    .overlay(alignment: data.blocking ? .trailing : .leading) {
                                        Circle().fill(.white).padding(2.4)
                                    }
                            }.padding(.horizontal, 13).frame(height: compact ? 39 : 43).tile(radius: 25)
                        }.fixedSize().disabled(run != nil)
                            .accessibilityIdentifier("block").accessibilityValue(data.blocking ? "On" : "Off")
                    }
                }.font(.round(15)).padding(.horizontal, 12)
            } else {
                treats.frame(height: compact ? 39 : 43)
            }
            Spacer(minLength: 6)
            HStack(spacing: 12) {
                if let run {
                    Action(title: run.started == nil ? "Resume" : "Pause", symbol: run.started == nil ? "play.fill" : "pause.fill", mint: !focus, height: compact ? 49 : 55) {
                        studio.togglePause()
                    }
                    if !focus && run.rounds != nil { SkipBreak(size: 52) { studio.skipBreak() } }
                    Button { askStop = true } label: {
                        Image(systemName: "stop.fill").font(.round(19)).frame(width: 52, height: 52).tile(radius: 26)
                    }.accessibilityLabel("End session")
                } else {
                    Action(title: focus ? "Start focus" : "Start break", symbol: "play.fill", mint: !focus, height: compact ? 49 : big ? 62 : 55) {
                        studio.start()
                    }
                }
            }.padding(.horizontal, big ? 34 : 27)
        }.padding(.top, compact ? 15 : 22).padding(.bottom, compact ? 17 : 21)
            .alert("End this session?", isPresented: $askStop) {
                Button("Keep going", role: .cancel) {}
                Button("End session", role: .destructive) { studio.finish() }
            } message: { Text(focus ? "Your study time and earned coins will be saved." : "You can start another timer whenever you like.") }
    }
    /// How many focus sessions follow each other.
    var rounds: some View {
        Menu {
            Section("Rounds follow each other by themselves, with \(data.breakMinutes)-minute breaks between them.") {
                Picker("Rounds", selection: $studio.data.rounds) {
                    Text("Just once").tag(1)
                    ForEach(2...Rounds.most, id: \.self) { Text("\($0) rounds").tag($0) }
                }
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "repeat").foregroundStyle(data.rounds > 1 ? Color.rose : Color.malt)
                Text(Edition.community ? (data.rounds == 1 ? "Once" : "\(data.rounds) rounds") : "\(data.rounds)×")
            }.font(.round(15)).foregroundStyle(Color.cocoa).padding(.horizontal, 14).frame(height: compact ? 39 : 43).tile(radius: 25)
        }.fixedSize().accessibilityLabel(data.rounds == 1 ? "Rounds, just once" : "Rounds, \(data.rounds)").accessibilityIdentifier("roundsMenu")
    }
    /// What your buddy has during the break.
    var treats: some View {
        let owned = Item.allCases.filter { $0.kind == .treat && data.owned.contains($0) }
        return Menu {
            Picker("On my break", selection: $studio.data.treat) {
                Text("Just resting").tag(Item?.none)
                ForEach(owned) { Text($0.details.name).tag(Item?.some($0)) }
            }
            Button { studio.panel = .treats } label: { Label("Find more in the shop", systemImage: "cart") }
        } label: {
            HStack(spacing: 8) {
                if let treat = data.treat { Sticker(treat.id, 27) } else { Image(systemName: "cup.and.saucer.fill").foregroundStyle(Color.sea) }
                Text(data.treat?.details.name ?? "Pick a treat")
                Image(systemName: "chevron.down").font(.round(11, .heavy))
            }.font(.round(15)).foregroundStyle(Color.cocoa).padding(.horizontal, 16).frame(height: compact ? 39 : 43).tile(radius: 25)
        }.accessibilityIdentifier("treat")
    }
    func progress(_ run: Run) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { tick in
            VStack(spacing: 9) {
                HStack(spacing: 7) {
                    if focus {
                        Circle().fill(Color(hex: data.subject.color)).frame(width: 12,height: 12)
                        Text(data.subject.name).lineLimit(1)
                        Spacer()
                        if run.protected {
                            Image(systemName: "shield.fill").foregroundStyle(Color.sea)
                                .accessibilityLabel("App block bonus")
                        }
                        CoinCount(amount: data.coinsWithRounds(run, at: tick.date))
                        Text("earned").font(.round(15)).foregroundStyle(Color.malt)
                    } else {
                        Text("A little time to recharge").foregroundStyle(Color.sea).frame(maxWidth: .infinity)
                    }
                }
                RunBar(run: run, left: run.remaining(tick.date), height: 7)
            }.padding(.horizontal, big ? 40 : 33).frame(height: compact ? 39 : 43)
        }
    }
    func stepper(_ change: Int) -> some View {
        Button {
            let minutes = data.minutes
            let delta = (minutes <= 5 && change < 0) || (minutes < 5 && change > 0) ? 1 : 5
            studio.data.minutes += delta * change
        } label: {
            Image(systemName: change < 0 ? "minus" : "plus")
                .font(.round(19, .heavy)).foregroundStyle(Color.malt)
                .frame(width: 42, height: 42).tile(radius: 21).frame(width: 44, height: 44)
        }.accessibilityLabel(change < 0 ? "Decrease time" : "Increase time")
            .opacity(run == nil ? 1 : 0).disabled(run != nil || (change < 0 && data.minutes == 1) || (change > 0 && data.minutes == 240))
    }
}

private struct Dock: View {
    @EnvironmentObject var studio: Studio
    let small: Bool
    let buttons: [(String, Panel?)] = [("Focus", nil), ("Town", .town), ("Shop", .shop)] +
        (Edition.community ? [] : [("Friends", .friends)]) + [("Journal", .journal)]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(buttons.indices, id: \.self) { index in
                let (name, target) = buttons[index]
                Button { studio.panel = target } label: {
                    VStack(spacing: 4) {
                        Sticker(name, small ? 29 : 34)
                        Text(name).font(.round(small ? 12 : 13, .heavy)).foregroundStyle(index == 0 ? Color.rose : .malt)
                    }.frame(maxWidth: .infinity).padding(.vertical, 4)
                        .background {
                            if index == 0 { RoundedRectangle(cornerRadius: 20).fill(Color(light: 0xFFE7E5, dark: 0x4C2C2E)).frame(maxWidth: 68) }
                        }
                }.accessibilityAddTraits(index == 0 ? .isSelected : [])
            }
        }.padding(.horizontal, 10).frame(maxWidth: 550).frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.milk.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Rectangle().fill(Color.edge).frame(height: 1) }
    }
}
