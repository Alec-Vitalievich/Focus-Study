import SwiftUI

struct Journal: View {
    @EnvironmentObject var studio: Studio
    @State private var tab = 0
    @State private var date = Date.now
    @State private var day: Date?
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
        day = nil
    }
    var body: some View {
        let summary = report
        let subjects = studio.data.subjects.sorted { summary.totals[$0.id, default: 0] > summary.totals[$1.id, default: 0] }
        Page(title: "Study journal", icon: "Journal") {
            PickerBar(labels: ["Week", "Month"], index: $tab)
                .onChange(of: tab) { _, _ in date = .now; day = nil }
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
                if let day, let row = summary.days.first(where: { $0.date == day }) {
                    Text("\(day.formatted(.dateTime.month().day()))  ·  \(timeText(row.time))").font(.round(15)).foregroundStyle(Color.rose)
                }
            }.padding(19).tile()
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
    func chart(_ summary: Report) -> some View {
        let peak = max(60, summary.days.map(\.time).max() ?? 1)
        return HStack(alignment: .bottom, spacing: month ? 2 : 6) {
            ForEach(summary.days.indices, id: \.self) { idx in
                let row = summary.days[idx]
                let selected = row.date == day
                let height = max(4, row.time / peak * 100)
                Button { day = selected ? nil : row.date } label: {
                    VStack(spacing: 6) {
                        Capsule().fill(row.time == 0 ? Color.edge : selected ? Color.rose : Color.coral)
                            .frame(maxWidth: month ? 9 : 22).frame(height: height)
                            .frame(maxWidth: .infinity, minHeight: 100, alignment: .bottom)
                        if !month {
                            Text(row.date.formatted(.dateTime.weekday(.narrow))).font(.round(13)).foregroundStyle(Color.malt)
                        }
                    }.contentShape(Rectangle())
                }.accessibilityLabel("\(row.date.formatted(date: .abbreviated, time: .omitted)), \(timeText(row.time))")
            }
        }
    }
}
