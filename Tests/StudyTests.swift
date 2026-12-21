import Foundation

@main struct StudyTests {
    static func main() throws {
        var p = Profile()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        cal.firstWeekday = 2
        // Sunday night, on both a week and a month boundary.
        let now = ISO8601DateFormatter().date(from: "2026-05-31T23:59:30Z")!
        p.minutes = 2
        p.begin(at: now)
        precondition(p.coinsSoFar(p.current!, at: now + 35) == 1)
        p.current!.pause(now + 40)
        precondition(p.coinsSoFar(p.current!, at: now + 110) == 1)
        precondition(p.current!.remaining(now + 90) == 80)
        p.current!.started = now + 100
        p = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(p))
        precondition(p.current!.deadline == now + 180)
        let result = p.finish(at: now + 1200)!
        precondition(result.coins == 4 && result.run.earnedTime == 120)
        precondition(p.finish(at: now + 1201) == nil && p.balance == 124)
        for month in [false, true] {
            let a = Report(p.history, around: now, month: month, calendar: cal)
            let b = Report(p.history, around: now + 130, month: month, calendar: cal)
            precondition(a.total == 30 && b.total == 90)
            precondition(a.days.last?.time == 30 && b.days.first?.time == 90)
            precondition(b.totals[p.selected] == 90)
        }
        p.mode = .rest
        p.blocking = true
        p.begin(at: now)
        precondition(p.current!.protected == false && p.minutes == 5)
        precondition(p.finish(at: now + 300)?.coins == 0 && p.history.count == 1)
        p.mode = .focus
        p.selected = p.subjects[1].id
        p.begin(at: now)
        precondition(p.coinsSoFar(p.current!, at: now + 60) == 3)
        precondition(p.finish(at: now + 60)?.coins == 3)
        p.blocking = false
        for i in 0...1 {
            p.begin(at: now)
            precondition(p.finish(at: now + 15)?.coins == i)
        }
        precondition(p.balance == 128)
        precondition(p.buy(.nightstand) && !p.buy(.nightstand) && !p.buy(.kitten))
        p.put(.nightstand, in: .floor)
        p.put(.nightstand, in: .corner)
        p.put(.kitten, in: .left)
        precondition(p.setup[.floor] == nil && p.setup[.corner] == .nightstand && p.setup[.left] == .books)
        p.minutes = 0
        precondition(p.minutes == 1)
        p.minutes = 241
        precondition(p.minutes == 240 && p.breakMinutes == 5)
        print("Passed study, break, relaunched timer, reward, purchase, placement, tag, day, week and month checks.")
    }
}
