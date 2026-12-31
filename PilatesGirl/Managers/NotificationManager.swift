import Foundation
import UserNotifications

/// Gentle, self-care toned reminders (never guilt).
enum NotificationManager {
    static func requestAndSchedule(hour: Int = 8) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            schedule(hour: hour)
        }
    }

    static func schedule(hour: Int) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        scheduleFirstDaysNudges(center, hour: hour)
        let messages = [
            L("Your body deserves 10 soft minutes today 🌸"),
            L("Matcha, mat, me-time? Today's Pilates is ready 🍵"),
            L("No pressure, just a gentle stretch whenever you're ready 🎀"),
            L("Your streak flower is waiting to bloom 🌷"),
        ]
        for weekday in 1...7 {
            let content = UNMutableNotificationContent()
            content.title = "Pilates Girl"
            content.body = messages[weekday % messages.count]
            content.sound = .default
            var comps = DateComponents(); comps.weekday = weekday; comps.hour = hour; comps.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            center.add(UNNotificationRequest(identifier: "pg.daily.\(weekday)", content: content, trigger: trigger))
        }
        // Water nudge (kept once a day)
        let water = UNMutableNotificationContent()
        water.title = "Pilates Girl"
        water.body = L("Sip some water, pretty 💧")
        var wc = DateComponents(); wc.hour = 15
        center.add(UNNotificationRequest(identifier: "pg.water", content: water,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: wc, repeats: true)))
    }

    /// First three days build the habit: one-off nudges for day 1 evening, day 2 and day 3.
    private static func scheduleFirstDaysNudges(_ center: UNUserNotificationCenter, hour: Int) {
        let key = "pg.trialNudgesStart"
        let start = (UserDefaults.standard.object(forKey: key) as? Date) ?? Date()
        UserDefaults.standard.set(start, forKey: key)
        let plan: [(Int, Int, String)] = [
            (0, 19, L("Your first class is only 8 minutes. The coach shows every move 🌸")),
            (1, hour, L("Day 2 is ready: a new session, a little stronger than yesterday 💪")),
            (2, hour, L("Day 3: feel the difference in your core. Your session is waiting 🌷")),
        ]
        for (i, entry) in plan.enumerated() {
            guard var date = Calendar.current.date(byAdding: .day, value: entry.0, to: start) else { continue }
            date = Calendar.current.date(bySettingHour: entry.1, minute: 0, second: 0, of: date) ?? date
            guard date > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Pilates Girl"; content.body = entry.2; content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            center.add(UNNotificationRequest(identifier: "pg.trial.\(i)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }
}
