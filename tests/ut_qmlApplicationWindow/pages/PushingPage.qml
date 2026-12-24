import QtQuick
import Nemo.Controls

// A page in another folder than ApplicationWindow.qml that opens RelativePage.qml with a relative url, as an app does
Page {
    property var window: null

    function open(via) {
        if (via === "window.push") {
            return window.push("RelativePage.qml")
        } else if (via === "window.replace") {
            return window.replace("RelativePage.qml")
        } else if (via === "pageStack.replace") {
            return window.pageStack.replace("RelativePage.qml")
        }
        return window.pageStack.push("RelativePage.qml")
    }
}
