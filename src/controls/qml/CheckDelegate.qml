// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtQuick.Controls as Controls
import Nemo

// Controls qualified: Label is the Nemo one of this module
Controls.CheckDelegate {
    id: control

    property bool indeterminate: false

    implicitHeight: Math.max(Theme.itemHeightLarge, implicitContentHeight + topPadding + bottomPadding)
    leftPadding: Theme.itemHeightLarge / 2
    // The switch lines up with the arrow of ListViewItemWithActions
    rightPadding: Theme.itemSpacingLarge
    spacing: Theme.itemSpacingSmall

    indicator: CheckIndicator {
        x: control.mirrored ? control.leftPadding : control.width - width - control.rightPadding
        y: control.height / 2 - height / 2
        checked: control.checked
        indeterminate: control.indeterminate || control.checkState === Qt.PartiallyChecked
    }

    contentItem: Label {
        text: control.text
        wrapMode: Text.Wrap
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.mirrored ? control.indicator.width + control.spacing : 0
        rightPadding: control.mirrored ? 0 : control.indicator.width + control.spacing
    }

    // The pressed look of ListViewItemWithActions
    background: Rectangle {
        color: Theme.textColor
        opacity: 0.07
        visible: control.down
    }
}
