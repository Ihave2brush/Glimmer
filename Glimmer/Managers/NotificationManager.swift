//
//  NotificationManager.swift
//  Glimmer
//

import Foundation
import UserNotifications
import Combine

@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    
    @Published var isAuthorized = false
    
    private override init() {
        super.init()
        print("DEBUG: NotificationManager initializing and setting delegate...")
        UNUserNotificationCenter.current().delegate = self
        checkAuthorization()
    }
    
    // 處理前台通知顯示
    func userNotificationCenter(_ center: UNUserNotificationCenter, 
                                willPresent notification: UNNotification, 
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        print("DEBUG: Notification will present in foreground: \(notification.request.content.title)")
        // 在前台時也顯示橫幅、聲音與標記
        completionHandler([.banner, .list, .sound, .badge])
    }
    
    func requestAuthorization() {
        print("DEBUG: Requesting notification authorization...")
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("DEBUG: Authorization error: \(error.localizedDescription)")
            }
            print("DEBUG: Authorization granted: \(granted)")
            DispatchQueue.main.async {
                self.isAuthorized = granted
            }
        }
    }
    
    func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            print("DEBUG: Notification settings status: \(settings.authorizationStatus.rawValue)")
            DispatchQueue.main.async {
                self.isAuthorized = (settings.authorizationStatus == .authorized)
            }
        }
    }
    
    func scheduleDailyReminder(at date: Date, title: String = "Glimmer 陪伴時間", body: String = "現在是放鬆心情的好時機，來跟你的小夥伴聊聊吧！") {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily_reminder"])
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: date)
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_reminder", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("DEBUG: Error scheduling daily reminder: \(error.localizedDescription)")
            }
        }
    }

    func scheduleTestNotification(after timeInterval: TimeInterval, title: String, body: String) {
        print("DEBUG: Attempting to schedule test notification in \(timeInterval) seconds...")
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("DEBUG: Error scheduling test notification: \(error.localizedDescription)")
            } else {
                print("DEBUG: Test notification scheduled successfully with ID: \(request.identifier)")
            }
        }
    }
}
