import QtQuick
import Nemo
import Nemo.Controls

// A white icon file, set by the test, on the background of the theme
Rectangle {
    property string fileIcon

    width: 400
    height: 200
    color: Theme.backgroundColor

    ListViewItemWithActions {
        objectName: "colorized"
        width: 400
        height: 100
        icon: fileIcon
        showNext: false
    }

    ListViewItemWithActions {
        objectName: "notColorized"
        y: 100
        width: 400
        height: 100
        icon: fileIcon
        iconColorized: false
        showNext: false
    }
}
