import QtQuick
import qs.common

Label {
    property bool bad: false
    width: parent?.width ?? 0
    visible: text !== ""
    topPadding: 8
    wrapMode: Text.Wrap
    color: bad ? Theme.urgent : Theme.fgDim
}
