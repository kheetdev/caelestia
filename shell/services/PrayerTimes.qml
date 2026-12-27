pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import qs.services

// Prayer times for the configured place, computed by scripts/prayer_times.py.
//
// The calculation runs in Python rather than in QML because it is solar geometry, not layout, and
// because the script can be checked on its own: for Cairo it matches Aladhan's Egyptian method to
// the minute across the year, daylight saving included.
Singleton {
    id: root

    readonly property string city: GlobalConfig.services.prayerCity
    readonly property real latitude: GlobalConfig.services.prayerLatitude
    readonly property real longitude: GlobalConfig.services.prayerLongitude
    readonly property string method: GlobalConfig.services.prayerMethod
    // A week ahead, so the popout does not have to run the script for every day it shows.
    readonly property int days: 7

    readonly property bool configured: root.latitude !== 0 || root.longitude !== 0

    // "yyyy-MM-dd" -> { fajr, sunrise, dhuhr, asr, maghrib, isha }, times as "HH:MM".
    property var byDate: ({})
    property bool loading: false
    property string error: ""

    readonly property var order: ["fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha"]

    // One announcement per prayer per day: the timer ticks every minute, and the key it has
    // already announced is remembered so a slow minute cannot fire twice.
    property string _announced: ""

    function timesOn(date: date): var {
        return root.byDate[Qt.formatDate(date, "yyyy-MM-dd")] ?? null;
    }

    // The next prayer still ahead today, or tomorrow's Fajr once Isha has passed.
    function next(now: date): var {
        const today = root.timesOn(now);
        if (!today)
            return null;
        const minutes = now.getHours() * 60 + now.getMinutes();
        for (const key of ["fajr", "dhuhr", "asr", "maghrib", "isha"]) {
            const at = root.minutesOf(today[key]);
            if (at !== null && at > minutes)
                return { key: key, time: today[key], at: at };
        }
        const tomorrow = root.timesOn(new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1));
        if (tomorrow)
            return { key: "fajr", time: tomorrow.fajr, at: root.minutesOf(tomorrow.fajr) + 24 * 60, tomorrow: true };
        return null;
    }

    function minutesOf(hhmm: string): var {
        if (!hhmm)
            return null;
        const parts = hhmm.split(":");
        return parts.length === 2 ? Number(parts[0]) * 60 + Number(parts[1]) : null;
    }

    function prayerLabel(key: string): string {
        switch (key) {
        case "fajr": return qsTr("Fajr");
        case "sunrise": return qsTr("Sunrise");
        case "dhuhr": return qsTr("Dhuhr");
        case "asr": return qsTr("Asr");
        case "maghrib": return qsTr("Maghrib");
        case "isha": return qsTr("Isha");
        default: return "";
        }
    }

    function checkDue(): void {
        const now = new Date();
        const times = root.timesOn(now);
        if (!times)
            return;
        const minutes = now.getHours() * 60 + now.getMinutes();
        for (const key of ["fajr", "dhuhr", "asr", "maghrib", "isha"]) {
            const at = root.minutesOf(times[key]);
            if (at === null || at !== minutes)
                continue;
            const id = Qt.formatDate(now, "yyyy-MM-dd") + key;
            if (root._announced === id)
                return;
            root._announced = id;
            Toaster.toast(qsTr("Prayer time"), root.prayerLabel(key) + " " + times[key], "mosque");
            if (GlobalConfig.services.prayerAdhanEnabled)
                Audio.playSoundSource(Quickshell.shellPath("assets/audio/adhan.ogg"), true, GlobalConfig.services.prayerAdhanVolume);
            return;
        }
    }

    function refresh(): void {
        if (!root.configured)
            return;
        root.loading = true;
        prayerProcess.command = [
            "python3", Quickshell.shellPath("scripts/prayer_times.py"),
            "--lat", String(root.latitude),
            "--lon", String(root.longitude),
            "--city", root.city,
            "--method", root.method,
            "--days", String(root.days)
        ];
        prayerProcess.running = true;
    }

    function apply(text: string): void {
        try {
            const parsed = JSON.parse(text);
            const table = {};
            for (const day of parsed.days ?? [])
                table[day.date] = day;
            root.byDate = table;
            root.error = "";
        } catch (e) {
            root.error = String(e);
        }
    }

    onLatitudeChanged: root.refresh()
    onLongitudeChanged: root.refresh()
    onMethodChanged: root.refresh()
    Component.onCompleted: root.refresh()

    Process {
        id: prayerProcess

        stdout: StdioCollector {
            onStreamFinished: root.apply(text)
        }

        onExited: code => {
            root.loading = false;
            if (code !== 0 && root.error === "")
                root.error = `prayer_times.py exited with ${code}`;
        }
    }

    Timer {
        interval: 60 * 1000
        running: root.configured
        repeat: true
        onTriggered: root.checkDue()
    }

    Timer {
        // A day's times do not change, so one pass a day is enough; the week ahead is refetched.
        interval: 6 * 60 * 60 * 1000
        running: root.configured
        repeat: true
        onTriggered: root.refresh()
    }
}
