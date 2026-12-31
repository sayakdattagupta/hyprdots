import QtQuick
import qs.common

// the shortcuts of a window, for its bottom left corner: [[["Ctrl", "T"], "Skin tone"], ...]. Only what one would not guess.
// strip: next to each other at the bottom of a menu, otherwise below each other
Rectangle {
    id: root
    property var keys: []
    property bool strip: false
    property bool boxed: !strip        // with a background, where something is behind it
    property bool open: true
    property bool always: false        // there from the beginning, Ctrl+/ hides it
    property bool fixed: false         // cannot be hidden at all
    readonly property var all: fixed ? keys : [...keys, [["Ctrl", "/"], "Hide"]]
    readonly property real tall: list.implicitHeight      // without its background
    readonly property real pad: boxed ? 12 : 0
    visible: open && (fixed || (always ? !Hints.still : Hints.on)) && keys.length > 0
    width: strip ? parent.width - 2 * x : list.implicitWidth + 2 * pad
    height: (strip ? flow.height + 12 : list.implicitHeight) + 2 * pad
    color: boxed ? Theme.bg : "transparent"
    border { width: boxed ? 1 : 0; color: Theme.overlay }

    component Combo: Row {
        property var parts: []
        spacing: 4
        Repeater { model: parent.parts; KeyCap { required property var modelData; text: modelData } }
    }
    component About: Label { height: 24; color: Theme.fgDim; font.pixelSize: Theme.smallPx }

    MouseArea { property bool nokeys: true; anchors.fill: parent; enabled: root.boxed }      // clicks do not go through
    Rectangle { visible: root.strip; width: parent.width; height: 1; color: Theme.alpha(Theme.overlay, 0.6) }
    Flow {
        id: flow
        visible: root.strip
        y: 12; width: parent.width; spacing: 8
        Repeater {
            model: root.visible && root.strip ? root.all : []
            Row { required property var modelData; spacing: 8; rightPadding: 10; Combo { parts: modelData[0] } About { text: modelData[1] } }
        }
    }
    Grid {
        id: list
        visible: !root.strip
        x: root.pad; y: root.pad; columns: 2; columnSpacing: 12; rowSpacing: 8
        Repeater {
            model: root.visible && !root.strip ? root.all.reduce((out, k) => [...out, { keys: k[0], about: "" }, { keys: [], about: k[1] }], []) : []
            Row { required property var modelData; Combo { visible: modelData.keys.length > 0; parts: modelData.keys } About { visible: text !== ""; text: modelData.about } }
        }
    }
}
