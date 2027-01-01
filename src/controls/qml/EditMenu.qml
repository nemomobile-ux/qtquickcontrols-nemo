// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtQuick.Controls

import Nemo

// The Cut, Copy, Paste and Select all menu of TextField and TextArea; the strings keep the TextField context, where
// they are translated
Menu {
    id: menu
    // The TextField or TextArea the menu acts on (they have no common type with these methods)
    required property var editor

    parent: editor
    modal: false
    dim: false
    closePolicy: Popup.CloseOnPressOutside | Popup.CloseOnEscape
    topPadding: Theme.itemSpacingExtraSmall
    bottomPadding: Theme.itemSpacingExtraSmall

    background: Rectangle {
        implicitWidth: Theme.itemWidthMedium
        color: Theme.backgroundColor
        border.color: Theme.fillDarkColor
        border.width: 1
        radius: Theme.dp(4)
    }

    delegate: MenuItem {
        id: menuItem
        // For UI tests of the apps
        objectName: menuItem.action ? menuItem.action.objectName : ""
        visible: enabled
        implicitWidth: Theme.itemWidthMedium
        implicitHeight: enabled ? Theme.itemHeightSmall : 0
        height: implicitHeight
        leftPadding: Theme.itemSpacingMedium
        rightPadding: Theme.itemSpacingMedium

        contentItem: Text {
            text: menuItem.text
            font.pixelSize: Theme.fontSizeMedium
            font.family: Theme.fontFamily
            color: menuItem.enabled ? Theme.textColor : Theme.fillColor
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            color: menuItem.highlighted ? Theme.fillDarkColor : "transparent"
        }
    }

    Action {
        objectName: "editMenuCut"
        text: qsTranslate("TextField", "Cut")
        enabled: menu.editor.selectedText.length > 0 && !menu.editor.readOnly
        onTriggered: menu.editor.cut()
    }
    Action {
        objectName: "editMenuCopy"
        text: qsTranslate("TextField", "Copy")
        enabled: menu.editor.selectedText.length > 0
        onTriggered: menu.editor.copy()
    }
    Action {
        objectName: "editMenuPaste"
        text: qsTranslate("TextField", "Paste")
        enabled: menu.editor.canPaste && !menu.editor.readOnly
        onTriggered: menu.editor.paste()
    }
    Action {
        objectName: "editMenuSelectAll"
        text: qsTranslate("TextField", "Select all")
        enabled: menu.editor.text.length > 0
        onTriggered: menu.editor.selectAll()
    }
}
