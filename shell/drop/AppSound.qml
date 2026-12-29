import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common

// one program that makes sound: what it plays, its controls, its volume and its own mute button
Column {
    id: root
    property var node: null        // its sound, missing for a player that is paused
    property var player: null
    readonly property var audio: node?.audio ?? null
    readonly property string app: node ? Media.app(node) : player?.identity ?? ""
    readonly property string title: node ? Media.title(node) : player?.trackTitle ?? ""
    readonly property string about: node ? Media.about(node) : [player?.trackArtist, player?.identity].filter(t => t).join("  ·  ")
    readonly property string icon: Quickshell.iconPath(DesktopEntries.heuristicLookup(node?.properties["application.process.binary"] ?? player?.desktopEntry ?? app)?.icon ?? "", true)
                                   || Quickshell.iconPath(node?.properties["application.icon-name"] ?? "", true)
    width: parent?.width ?? 0
    topPadding: 4; bottomPadding: 4

    Item {
        width: parent.width; height: 42
        IconImage { id: picture; visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter; implicitSize: 24; source: root.icon }
        Label { visible: !picture.visible; width: 24; height: parent.height; horizontalAlignment: Text.AlignHCenter; text: Theme.ic.play ?? ""; color: Theme.fgDim }
        Column {
            x: 34
            width: parent.width - x - controls.width - 8
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: root.title; elide: Text.ElideRight; color: root.audio?.muted ? Theme.fgDim : Theme.fg }
            Label { width: parent.width; visible: text !== ""; text: root.about; elide: Text.ElideRight; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
        }
        Row {
            id: controls
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: root.player !== null
            width: visible ? implicitWidth : 0
            Button { width: 28; visible: root.player?.canGoPrevious ?? false; text: Theme.ic.prev ?? "<<"; onClicked: root.player.previous() }
            Button { width: 28; visible: root.player?.canTogglePlaying ?? false; text: (root.player?.isPlaying ? Theme.ic.pause : Theme.ic.play) ?? ">"; onClicked: root.player.togglePlaying() }
            Button { width: 28; visible: root.player?.canGoNext ?? false; text: Theme.ic.next ?? ">>"; onClicked: root.player.next() }
        }
    }
    VolumeLine { visible: root.node !== null; node: root.node; button: true }
}
