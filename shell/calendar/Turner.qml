import QtQuick

// the wheel or two fingers, one step at a time. Put it below what it belongs to, clicks go through
MouseArea {
    property real turned: 0
    signal steps(int n)
    acceptedButtons: Qt.NoButton
    onWheel: wheel => {   // touchpads send many small ones
        turned += wheel.angleDelta.y
        const n = Math.trunc(turned / 120)
        if (n) { turned -= n * 120; steps(n) }
    }
}
