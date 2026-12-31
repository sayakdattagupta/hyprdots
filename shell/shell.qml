//@ pragma UseQApplication
//@ pragma AppId hyprdots
//@ pragma Env QSG_RENDER_LOOP=basic
import Quickshell
import qs.bar
import qs.calendar
import qs.common
import qs.drop
import qs.settings
import qs.menu
import qs.notifications
import qs.osd
import qs.overview
import qs.polkit

ShellRoot {
    settings.watchFiles: false

    Variants {
        model: Quickshell.screens
        Bar {}
    }
    readonly property var menus: Menus   // a singleton starts when somebody asks for it
    readonly property var notices: Notices
    readonly property var dates: Dates
    readonly property var system: System
    readonly property var lowBattery: LowBattery
    readonly property var countdown: Countdown
    readonly property var portal: Portal
    readonly property var rotate: Rotate
    readonly property var clips: Clips
    readonly property var phone: Phone
    Popups {}
    Password {}
    DropWindow {}
    PairWindow {}
    Away {}
    LazyLoader {
        active: Settings.open   // takes no memory while closed
        SettingsWindow {}
    }
    LazyLoader {
        active: Dates.open
        CalendarWindow {}
    }
    LazyLoader {
        active: Training.open
        TrainingPanel {}
    }
    KeepIt {}
    Osd {}
    Overview {}
}
