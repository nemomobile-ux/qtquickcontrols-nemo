import QtQuick
import Nemo
import Nemo.Controls

Item {
    width: 600
    height: 100

    property int actionClicks: 0

    ListViewItemWithActions {
        x: 200
        width: 400
        height: 100
        actions: [
            ActionButton {
                onClicked: actionClicks++
            }
        ]
    }
}
