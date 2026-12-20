import QtQuick
import Nemo
import Nemo.Controls

Rectangle {
    property color textColor: Theme.textColor

    width: 400
    height: 200
    color: "gray"

    // "black" is a black icon of the test theme
    ListViewItemWithActions {
        objectName: "colorized"
        width: 400
        height: 100
        icon: "image://theme/black"
        showNext: false
    }

    ListViewItemWithActions {
        objectName: "notColorized"
        y: 100
        width: 400
        height: 100
        icon: "image://theme/black"
        iconColorized: false
        showNext: false
    }
}
