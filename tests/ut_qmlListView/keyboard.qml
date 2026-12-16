import QtQuick
import QtQuick.Controls
import Nemo
import Nemo.Controls

ListView {
    objectName: "list"
    width: 200
    height: 400
    focus: true
    model: 3
    delegate: Item {
        width: 200
        height: 40
    }
}
