import SwiftUI

/// What’s coming up, soonest first, with the ones that are over at the end.
struct ExamsPage: View {
    @EnvironmentObject var studio: Studio
    @State private var draft = Exam(name: "", day: .now)
    @State private var editing = false
    @FocusState private var field: Bool
    private var trimmed: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var index: Int? { studio.data.exams.firstIndex { $0.id == draft.id } }
    private var sorted: [Exam] {
        let all = studio.data.exams.sorted { $0.day < $1.day }
        return all.filter { $0.daysLeft(at: .now) >= 0 } + all.filter { $0.daysLeft(at: .now) < 0 }.reversed()
    }
    var body: some View {
        Page(title: editing ? (index == nil ? "New date" : "Edit date") : "Exams and due dates", icon: "Journal") {
            if editing { editor } else { list }
        }
    }
    @ViewBuilder private var list: some View {
        if studio.data.exams.isEmpty {
            Hint("Add an exam or something to hand in, and the days left show on your home screen.")
        }
        ForEach(sorted) { exam in
            let left = exam.daysLeft(at: .now)
            Button { draft = exam; editing = true } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(exam.name).font(.round(17, .heavy)).multilineTextAlignment(.leading)
                        Text(exam.day.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.round(14)).foregroundStyle(Color.malt)
                        if left >= 0, let task = studio.data.subjects.first(where: { $0.id == exam.subject }) {
                            Text("\(timeText(studio.data.recentStudy(for: exam, at: .now))) of \(task.name) in the last 7 days").font(.round(14))
                                .foregroundStyle(Color.malt).multilineTextAlignment(.leading)
                        }
                    }
                    Spacer()
                    Text(countdownText(left)).font(.round(15, .heavy)).foregroundStyle(left < 0 ? Color.malt : Color.rose).fixedSize()
                }.padding(16).frame(maxWidth: .infinity, alignment: .leading).tile().opacity(left < 0 ? 0.65 : 1)
            }.accessibilityIdentifier("exam-" + exam.name)
        }
        Action(title: "Add a date", symbol: "plus") {
            draft = Exam(name: "", day: Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now, subject: nil)
            editing = true
            field = true
        }
    }
    @ViewBuilder private var editor: some View {
        Text("What is it?").font(.round(17))
        TextField("e.g. Biology exam", text: $draft.name).focused($field).submitLabel(.done).padding().tile()
            .onChange(of: draft.name) { _, name in draft.name = String(name.prefix(42)) }.accessibilityIdentifier("examName")
        DatePicker("Day", selection: $draft.day, displayedComponents: .date).padding().tile()
        HStack {
            Text("Study task")
            Spacer()
            Picker("Study task", selection: $draft.subject) {
                Text("None").tag(UUID?.none)
                ForEach(studio.data.subjects.filter { !$0.archived || $0.id == draft.subject }) { Text($0.name).tag(UUID?.some($0.id)) }
            }.labelsHidden().tint(.rose)
        }.padding().tile()
        Hint("With a study task, you can see how much you’ve studied for it this week.")
        Action(title: "Save date", symbol: "checkmark") {
            draft.name = trimmed
            draft.day = Exam.midday(draft.day)
            if let index { studio.data.exams[index] = draft } else { studio.data.exams.append(draft) }
            editing = false
        }.disabled(trimmed.isEmpty)
        if let index {
            Button("Delete date") {
                studio.data.exams.remove(at: index)
                editing = false
            }.foregroundStyle(Color.rose).padding(.vertical, 8)
        }
        Button("Back to dates") { editing = false }.padding(.vertical, 8)
    }
}

/// The next exam, beside the daily goal on the home screen.
struct ExamPill: View {
    let exam: Exam
    var action: () -> Void
    var body: some View {
        let words = "\(exam.name) \(countdownText(exam.daysLeft(at: .now)))"
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "calendar").foregroundStyle(Color.rose)
                Text(words)
            }.font(.round(13, .heavy)).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 11).frame(height: 30).floating().frame(height: 44)
        }.accessibilityLabel(words + ". Open exams and due dates").accessibilityIdentifier("exam")
    }
}
