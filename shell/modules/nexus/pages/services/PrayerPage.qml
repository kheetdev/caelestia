pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    // A short list of places people ask for, with the method each one usually uses. Typing a
    // name filters it; anything else is set by hand with the latitude and longitude below.
    readonly property var places: [
        { name: qsTr("Cairo"), lat: 30.0444, lon: 31.2357, method: "egypt" },
        { name: qsTr("Alexandria"), lat: 31.2001, lon: 29.9187, method: "egypt" },
        { name: qsTr("Giza"), lat: 30.0131, lon: 31.2089, method: "egypt" },
        { name: qsTr("Mecca"), lat: 21.4225, lon: 39.8262, method: "umm_al_qura" },
        { name: qsTr("Medina"), lat: 24.5247, lon: 39.5692, method: "umm_al_qura" },
        { name: qsTr("Riyadh"), lat: 24.7136, lon: 46.6753, method: "umm_al_qura" },
        { name: qsTr("Jeddah"), lat: 21.4858, lon: 39.1925, method: "umm_al_qura" },
        { name: qsTr("Dubai"), lat: 25.2048, lon: 55.2708, method: "dubai" },
        { name: qsTr("Abu Dhabi"), lat: 24.4539, lon: 54.3773, method: "dubai" },
        { name: qsTr("Doha"), lat: 25.2854, lon: 51.531, method: "umm_al_qura" },
        { name: qsTr("Kuwait City"), lat: 29.3759, lon: 47.9774, method: "umm_al_qura" },
        { name: qsTr("Amman"), lat: 31.9454, lon: 35.9284, method: "mwl" },
        { name: qsTr("Jerusalem"), lat: 31.7683, lon: 35.2137, method: "mwl" },
        { name: qsTr("Beirut"), lat: 33.8938, lon: 35.5018, method: "mwl" },
        { name: qsTr("Damascus"), lat: 33.5138, lon: 36.2765, method: "mwl" },
        { name: qsTr("Baghdad"), lat: 33.3152, lon: 44.3661, method: "karachi" },
        { name: qsTr("Khartoum"), lat: 15.5007, lon: 32.5599, method: "egypt" },
        { name: qsTr("Tripoli"), lat: 32.8872, lon: 13.1913, method: "mwl" },
        { name: qsTr("Tunis"), lat: 36.8065, lon: 10.1815, method: "mwl" },
        { name: qsTr("Algiers"), lat: 36.7538, lon: 3.0588, method: "mwl" },
        { name: qsTr("Casablanca"), lat: 33.5731, lon: -7.5898, method: "mwl" },
        { name: qsTr("Istanbul"), lat: 41.0082, lon: 28.9784, method: "turkey" },
        { name: qsTr("Karachi"), lat: 24.8607, lon: 67.0011, method: "karachi" },
        { name: qsTr("Lahore"), lat: 31.5204, lon: 74.3587, method: "karachi" },
        { name: qsTr("Dhaka"), lat: 23.8103, lon: 90.4125, method: "karachi" },
        { name: qsTr("Kuala Lumpur"), lat: 3.139, lon: 101.6869, method: "mwl" },
        { name: qsTr("Jakarta"), lat: -6.2088, lon: 106.8456, method: "mwl" },
        { name: qsTr("London"), lat: 51.5074, lon: -0.1278, method: "mwl" },
        { name: qsTr("Paris"), lat: 48.8566, lon: 2.3522, method: "mwl" },
        { name: qsTr("Berlin"), lat: 52.52, lon: 13.405, method: "mwl" },
        { name: qsTr("New York"), lat: 40.7128, lon: -74.006, method: "isna" },
        { name: qsTr("Toronto"), lat: 43.6532, lon: -79.3832, method: "isna" }
    ]

    readonly property list<MenuItem> methodItems: [
        MenuItem { text: qsTr("Egyptian General Authority"); value: "egypt" },
        MenuItem { text: qsTr("Muslim World League"); value: "mwl" },
        MenuItem { text: qsTr("Umm al-Qura"); value: "umm_al_qura" },
        MenuItem { text: qsTr("ISNA"); value: "isna" },
        MenuItem { text: qsTr("University of Islamic Sciences, Karachi"); value: "karachi" },
        MenuItem { text: qsTr("Diyanet, Turkey"); value: "turkey" },
        MenuItem { text: qsTr("Dubai"); value: "dubai" }
    ]

    readonly property list<MenuItem> intervalItems: [
        MenuItem { text: qsTr("Every 15 minutes"); value: 15 },
        MenuItem { text: qsTr("Every 30 minutes"); value: 30 },
        MenuItem { text: qsTr("Every hour"); value: 60 },
        MenuItem { text: qsTr("Every 2 hours"); value: 120 },
        MenuItem { text: qsTr("Every 3 hours"); value: 180 }
    ]

    readonly property list<MenuItem> kindItems: [
        MenuItem { text: qsTr("Peace and blessings be upon the Prophet"); value: "salawat" },
        MenuItem { text: qsTr("A dhikr"); value: "dhikr" },
        MenuItem { text: qsTr("My own text"); value: "custom" }
    ]

    function intervalLabel(minutes: int): string {
        return minutes % 60 === 0 ? qsTr("Every %1 hours").arg(minutes / 60) : qsTr("Every %1 minutes").arg(minutes);
    }

    readonly property string query: searchField.field.text.trim().toLowerCase()
    readonly property var matches: root.query === "" ? [] : root.places.filter(p => p.name.toLowerCase().includes(root.query)).slice(0, 6)

    readonly property string todayLine: {
        const t = PrayerTimes.timesOn(new Date());
        if (!t)
            return qsTr("Set a place to see the times.");
        return [["fajr", qsTr("Fajr")], ["sunrise", qsTr("Sunrise")], ["dhuhr", qsTr("Dhuhr")],
                ["asr", qsTr("Asr")], ["maghrib", qsTr("Maghrib")], ["isha", qsTr("Isha")]]
            .filter(([key]) => t[key])
            .map(([key, name]) => `${name} ${t[key]}`)
            .join(" · ");
    }

    function pick(place: var): void {
        GlobalConfig.services.prayerCity = place.name;
        GlobalConfig.services.prayerLatitude = place.lat;
        GlobalConfig.services.prayerLongitude = place.lon;
        GlobalConfig.services.prayerMethod = place.method;
        GlobalConfig.save();
        searchField.clear();
        PrayerTimes.refresh();
    }

    function applyManual(): void {
        GlobalConfig.services.prayerLatitude = Number(latField.field.text.replace(",", ".")) || 0;
        GlobalConfig.services.prayerLongitude = Number(lonField.field.text.replace(",", ".")) || 0;
        GlobalConfig.save();
        PrayerTimes.refresh();
    }

    title: qsTr("Prayer times")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        SettingsSection {
            title: qsTr("Place")

            TextFieldRow {
                id: searchField

                label: qsTr("City")
                placeholderText: GlobalConfig.services.prayerCity !== "" ? GlobalConfig.services.prayerCity : qsTr("Search a city")
            }

            ConnectedRect {
                Layout.fillWidth: true
                visible: root.matches.length > 0
                implicitHeight: matchColumn.implicitHeight + Tokens.padding.medium * 2

                ColumnLayout {
                    id: matchColumn

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    spacing: 0

                    Repeater {
                        model: root.matches

                        Item {
                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: matchText.implicitHeight + Tokens.padding.small * 2

                            StyledText {
                                id: matchText

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                color: matchArea.containsMouse ? Colours.palette.m3primary : Colours.palette.m3onSurface
                                font: Tokens.font.body.medium
                            }

                            MouseArea {
                                id: matchArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.pick(modelData)
                            }
                        }
                    }
                }
            }

            TextFieldRow {
                id: latField

                label: qsTr("Latitude")
                placeholderText: String(GlobalConfig.services.prayerLatitude)
                onEditingFinished: root.applyManual()
            }

            TextFieldRow {
                id: lonField

                label: qsTr("Longitude")
                placeholderText: String(GlobalConfig.services.prayerLongitude)
                onEditingFinished: root.applyManual()
            }
        }

        SettingsSection {
            title: qsTr("Method")

            SelectRow {
                Layout.fillWidth: true
                label: qsTr("Calculation method")
                subtext: qsTr("Which angles the times are computed from")
                fallbackIcon: "mosque"
                fallbackText: root.methodItems.find(item => item.value === GlobalConfig.services.prayerMethod)?.text ?? qsTr("Egyptian General Authority")

                menuItems: root.methodItems
                active: root.methodItems.find(item => item.value === GlobalConfig.services.prayerMethod) ?? null

                onSelected: item => {
                    GlobalConfig.services.prayerMethod = item.value;
                    GlobalConfig.save();
                    PrayerTimes.refresh();
                }
            }
        }

        SettingsSection {
            title: qsTr("Today")

            ConnectedRect {
                Layout.fillWidth: true
                implicitHeight: todayText.implicitHeight + Tokens.padding.medium * 2

                StyledText {
                    id: todayText

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    text: root.todayLine
                    color: PrayerTimes.error !== "" ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                    font: NexusStyle.secondaryFont
                    wrapMode: Text.Wrap
                }
            }
        }

        SettingsSection {
            title: qsTr("Adhan")

            ToggleRow {
                id: adhanToggle

                Layout.fillWidth: true
                text: qsTr("Play the adhan at prayer time")
                checked: GlobalConfig.services.prayerAdhanEnabled
                onToggled: {
                    GlobalConfig.services.prayerAdhanEnabled = adhanToggle.checked;
                    GlobalConfig.save();
                }
            }

            TextFieldRow {
                id: adhanVolumeField

                Layout.fillWidth: true
                visible: adhanToggle.checked
                label: qsTr("Volume")
                placeholderText: qsTr("%1%").arg(Math.round(GlobalConfig.services.prayerAdhanVolume * 100))

                onEditingFinished: {
                    const value = Number(adhanVolumeField.field.text);
                    if (value >= 0 && value <= 100) {
                        GlobalConfig.services.prayerAdhanVolume = value / 100;
                        GlobalConfig.save();
                    }
                }
            }
        }

        SettingsSection {
            title: qsTr("Reminders")

            ToggleRow {
                id: reminderToggle

                Layout.fillWidth: true
                text: qsTr("Remind me on an interval")
                checked: GlobalConfig.services.prayerReminderEnabled
                onToggled: {
                    GlobalConfig.services.prayerReminderEnabled = reminderToggle.checked;
                    GlobalConfig.save();
                }
            }

            SelectRow {
                Layout.fillWidth: true
                label: qsTr("How often")
                fallbackText: root.intervalLabel(GlobalConfig.services.prayerReminderMinutes)
                menuItems: root.intervalItems
                active: root.intervalItems.find(item => item.value === GlobalConfig.services.prayerReminderMinutes) ?? null

                onSelected: item => {
                    GlobalConfig.services.prayerReminderMinutes = item.value;
                    GlobalConfig.save();
                }
            }

            SelectRow {
                Layout.fillWidth: true
                label: qsTr("What it says")
                fallbackText: root.kindItems.find(item => item.value === GlobalConfig.services.prayerReminderKind)?.text ?? qsTr("Peace and blessings be upon the Prophet")
                menuItems: root.kindItems
                active: root.kindItems.find(item => item.value === GlobalConfig.services.prayerReminderKind) ?? null

                onSelected: item => {
                    GlobalConfig.services.prayerReminderKind = item.value;
                    GlobalConfig.save();
                }
            }

            TextFieldRow {
                id: customField

                Layout.fillWidth: true
                visible: GlobalConfig.services.prayerReminderKind === "custom"
                label: qsTr("Your text")
                placeholderText: GlobalConfig.services.prayerReminderText !== "" ? GlobalConfig.services.prayerReminderText : qsTr("Type what you want to be reminded of")

                onEditingFinished: {
                    GlobalConfig.services.prayerReminderText = customField.field.text;
                    GlobalConfig.save();
                }
            }

            TextFieldRow {
                id: quietStartField

                Layout.fillWidth: true
                label: qsTr("Quiet from")
                placeholderText: qsTr("%1 o'clock").arg(GlobalConfig.services.prayerQuietStart)

                onEditingFinished: {
                    const hour = Number(quietStartField.field.text);
                    if (hour >= 0 && hour <= 23) {
                        GlobalConfig.services.prayerQuietStart = hour;
                        GlobalConfig.save();
                    }
                }
            }

            TextFieldRow {
                id: quietEndField

                Layout.fillWidth: true
                label: qsTr("Quiet until")
                placeholderText: qsTr("%1 o'clock").arg(GlobalConfig.services.prayerQuietEnd)

                onEditingFinished: {
                    const hour = Number(quietEndField.field.text);
                    if (hour >= 0 && hour <= 23) {
                        GlobalConfig.services.prayerQuietEnd = hour;
                        GlobalConfig.save();
                    }
                }
            }
        }
    }
}
