import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common

// the hidden windows, a click brings one to this workspace
Column {
    id: root
    width: 380
    Head { text: "Hidden windows" }
    Repeater {
        model: Windows.hidden
        Entry {
            required property var modelData
            glyph: Theme.ic.window ?? ""
            text: modelData.title.trim() || (modelData.wayland?.appId ?? "Window")
            onClicked: { const w = modelData; Drops.close(); Windows.bring(w) }
        }
    }
    Component.onCompleted: if (!Windows.hidden.length) Drops.close()
}
