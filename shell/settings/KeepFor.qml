import QtQuick
import qs.common

// how long something is kept, in days
Choices {
    property bool never: true
    options: [...(never ? [{ value: 0, text: "Never" }] : []), { value: 1, text: "1 day" }, { value: 7, text: "1 week" }, { value: 30, text: "1 month" }, { value: 90, text: "3 months" }]
}
