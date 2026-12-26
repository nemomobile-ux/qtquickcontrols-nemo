import QtQuick
import QtQuick.Controls
import Nemo

CheckBox {
    id: control

    property int fontSize: Theme.fontSizeSmall

    property bool indeterminate: false

    indicator: CheckIndicator {
        y: control.height / 2 - height / 2
        checked: control.checked
        indeterminate: control.indeterminate
    }

    contentItem: Label {
        text: control.text
        color: Theme.textColor
        font.pixelSize:control.fontSize
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.indicator.width + control.spacing
    }

    spacing: Theme.itemSpacingSmall
}
