import QtQuick
import qs.common

Column {
    id: root
    readonly property bool isPage: true
    required property string name
    property string query: ""
    readonly property bool current: Settings.page === name
    // hidden while the search finds nothing on it
    visible: query ? children.some(c => c.title !== undefined && c.available && c.found) : current
    width: parent?.width ?? 0
    spacing: 8
    function matches(text) {   // every typed word has to start one of the words. "alt+w" works too
        const words = (name + " " + text).toLowerCase().split(/[\s+,.:;()"\/-]+/)
        return query.toLowerCase().split(/[\s+]+/).every(q => !q || words.some(w => w.startsWith(q)))
    }
    Label { visible: root.query !== "" || !Settings.tabs   // the tabs say it already
            text: root.name; color: Theme.accent; font { bold: true; pixelSize: Theme.fontPx + 4 } height: 38 }
}
