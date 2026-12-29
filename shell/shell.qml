//@ pragma UseQApplication
//@ pragma AppId hyprdots
//@ pragma Env QSG_RENDER_LOOP=basic
import Quickshell
import qs.bar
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
    Popups {}
    Password {}
    DropWindow {}
    LazyLoader {
        active: Settings.open   // takes no memory while closed
        SettingsWindow {}
    }
    KeepIt {}
    Osd {}
    Overview {}
}
