import Foundation
import UserNotifications

enum ReminderNotificationService {
    private static let trialReminderID = "leasesnap.trial.day5"

    static func scheduleTrialDay5Reminder(annualPrice: String) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
        } else if settings.authorizationStatus != .authorized && settings.authorizationStatus != .provisional {
            return
        }

        let content = UNMutableNotificationContent()
        content.title = L10n.tr("notif.trialDay5Title")
        content.body = L10n.format("notif.trialDay5BodyFormat", annualPrice)
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5 * 24 * 60 * 60, repeats: false)
        let request = UNNotificationRequest(identifier: trialReminderID, content: content, trigger: trigger)
        center.removePendingNotificationRequests(withIdentifiers: [trialReminderID])
        try? await center.add(request)
    }

    static func scheduleMoveOutReminder(inspection: Inspection, daysFromNow: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return false }
        } else if settings.authorizationStatus != .authorized && settings.authorizationStatus != .provisional {
            return false
        }

        let id = "leasesnap.moveout.\(inspection.id.uuidString)"
        let content = UNMutableNotificationContent()
        content.title = L10n.format("notif.moveOutTitleFormat", inspection.displayTitle)
        content.body = L10n.format("notif.moveOutBodyFormat", inspection.reportNumber)
        content.sound = .default

        let interval = TimeInterval(max(1, daysFromNow) * 24 * 60 * 60)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.removePendingNotificationRequests(withIdentifiers: [id])
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }
}
