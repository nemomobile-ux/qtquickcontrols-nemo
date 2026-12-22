import QtQuick
import Nemo
import Nemo.Controls

// A ButtonRow inside a disabled item is disabled too, as every other item
Item {
    width: 400
    height: 100
    enabled: false

    ButtonRow {
        objectName: "row"
        model: ListModel {
            ListElement { name: "One" }
            ListElement { name: "Two" }
        }
    }
}
