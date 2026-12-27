pragma Singleton

import QtQuick
import Quickshell
import Caelestia
import Caelestia.Config
import qs.services

// Reminders on an interval: praise on the Prophet, a dhikr, or whatever the person typed.
//
// They arrive as the shell's own toast rather than a desktop notification: a toast is drawn by
// the shell itself, so it works with no notification daemon, does not pretend to come from an
// application, and leaves no entry in the notification history for a reminder that has already
// been read.
Singleton {
    id: root

    readonly property bool enabled: GlobalConfig.services.prayerReminderEnabled
    readonly property int minutes: Math.max(5, GlobalConfig.services.prayerReminderMinutes)
    readonly property string kind: GlobalConfig.services.prayerReminderKind
    readonly property string custom: GlobalConfig.services.prayerReminderText

    // Quiet hours are two whole hours, and a range that wraps past midnight is normal.
    readonly property int quietStart: GlobalConfig.services.prayerQuietStart
    readonly property int quietEnd: GlobalConfig.services.prayerQuietEnd

    readonly property var dhikr: [
        qsTr("Subhan Allah"),
        qsTr("Alhamdulillah"),
        qsTr("Allahu Akbar"),
        qsTr("La ilaha illa Allah"),
        qsTr("Astaghfirullah"),
        qsTr("La hawla wa la quwwata illa billah")
    ]

    function inQuietHours(now: date): bool {
        if (root.quietStart === root.quietEnd)
            return false;
        const hour = now.getHours();
        return root.quietStart < root.quietEnd
            ? hour >= root.quietStart && hour < root.quietEnd
            : hour >= root.quietStart || hour < root.quietEnd;
    }

    function text(): string {
        if (root.kind === "dhikr")
            return root.dhikr[Math.floor(Math.random() * root.dhikr.length)];
        if (root.kind === "custom" && root.custom.trim() !== "")
            return root.custom.trim();
        return qsTr("Peace and blessings be upon the Prophet");
    }

    function fire(): void {
        if (!root.enabled || root.inQuietHours(new Date()))
            return;
        Toaster.toast(qsTr("Reminder"), root.text(), "notifications");
    }

    Timer {
        interval: root.minutes * 60000
        running: root.enabled
        repeat: true
        onTriggered: root.fire()
    }
}
