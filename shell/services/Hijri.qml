pragma Singleton

import QtQuick
import Quickshell
import qs.services
import "hijri.js" as Table

// The Umm al-Qura date, the Hijri calendar Saudi Arabia uses.
//
// The table in hijri.js is a list of month starts taken from the printed calendar, not the
// arithmetic (tabular) calendar most libraries fall back to: a month begins on the evening the
// moon is seen in Mecca, so it cannot be computed. Outside the table's years the module answers
// from the arithmetic calendar, which is close but can be a day out.
Singleton {
    id: root

    readonly property var today: Table.toHijri(Time.date.getFullYear(), Time.date.getMonth() + 1, Time.date.getDate())

    //: Name of a Hijri month, in order from Muharram.
    readonly property var monthKeys: [
        qsTr("Muharram"), qsTr("Safar"), qsTr("Rabi al-Awwal"), qsTr("Rabi al-Thani"),
        qsTr("Jumada al-Ula"), qsTr("Jumada al-Akhirah"), qsTr("Rajab"), qsTr("Shaban"),
        qsTr("Ramadan"), qsTr("Shawwal"), qsTr("Dhu al-Qidah"), qsTr("Dhu al-Hijjah")
    ]

    function monthName(month: int): string {
        return root.monthKeys[((month - 1) % 12 + 12) % 12];
    }

    //: The Hijri date of a day, e.g. "17 Rajab 1448". The digits follow the locale.
    function text(date: date): string {
        const h = Table.toHijri(date.getFullYear(), date.getMonth() + 1, date.getDate());
        if (!h)
            return "";
        return Time.locale.toString(h.day) + " " + root.monthName(h.month) + " " + Time.locale.toString(h.year);
    }
}
