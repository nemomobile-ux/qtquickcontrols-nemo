/*
 * Copyright (C) 2013 Andrea Bernabei <and.bernabei@gmail.com>
 * Copyright (C) 2021-2025 Chupligin Sergey <neochapay@gmail.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Library General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Library General Public License for more details.
 *
 * You should have received a copy of the GNU Library General Public License
 * along with this library; see the file COPYING.LIB.  If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 */

import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

Page {
    id: root

    property var oldItem

    headerTools: HeaderToolsLayout {
        showBackButton: true;
        title: qsTr("Live Coding Arena")
    }

    // An error keeps the last working item on screen
    function updateLiveItem() {
        let item = null
        try {
            item = Qt.createQmlObject(txt.text, compItem, "LiveCodingItem")
        } catch (err) {
            txt.qmlError = true
            errorTxt.text = ""
            for (let i = 0; i < err.qmlErrors.length; i++) {
                errorTxt.text += "Line " + err.qmlErrors[i].lineNumber + ": " + err.qmlErrors[i].message + "\n"
            }
            return
        }
        txt.qmlError = false
        errorTxt.text = "No errors"
        if (oldItem) oldItem.destroy()
        oldItem = item
    }

    // Shows the example snippet
    Component.onCompleted: updateLiveItem()

    // Updates the item when the typing stops
    Timer {
        id: liveTimer
        interval: 1000
        onTriggered: root.updateLiveItem()
    }

    SplitView {
        anchors.fill: parent
        orientation: root.width > root.height ? Qt.Horizontal : Qt.Vertical

        //If we don't wrap ColumnLayout in an Item, the split view doesn't work :/
        Item {
            SplitView.preferredWidth: root.width / 2
            SplitView.preferredHeight: root.height / 2

            Button {
                id: btn
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                // Keeps the focus and the keyboard in the editor
                focusPolicy: Qt.NoFocus
                text:  qsTr("Update LiveItem")
                onClicked: root.updateLiveItem()
            }

            Flickable {
                id: editorFlick
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: btn.bottom
                anchors.bottom: errorBox.top
                clip: true

                // Scrolls the Flickable to the cursor
                TextArea.flickable: TextArea {
                    id: txt
                    wrapMode: TextEdit.Wrap
                    textFormat: Text.PlainText
                    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                    color: Theme.textColor
                    selectionColor: Theme.accentColor
                    selectedTextColor: Theme.textColorOn(Theme.accentColor)
                    font.pixelSize: Theme.fontSizeSmall
                    // Not every style draws one, and the default one is white
                    background: Rectangle {
                        color: Theme.backgroundColor
                        border.color: Theme.fillDarkColor
                    }
                    text: "import QtQuick\n"
                          + "import Nemo.Controls\n\n"
                          + "Item {\n"
                          + "    anchors.fill: parent\n\n"
                          + "    Button {\n"
                          + "        anchors.centerIn: parent\n"
                          + "        text: \"Click me\"\n"
                          + "        onClicked: text = \"Clicked\"\n"
                          + "    }\n"
                          + "}\n"

                    property bool qmlError: false
                    onTextChanged: liveTimer.restart()
                }
            }

            ScrollDecorator {
                flickable: editorFlick
            }

            Rectangle {
                color: Theme.fillDarkColor
                radius: 5
                width: lineTxt.width + 20
                height: lineTxt.height + 20
                anchors.bottom: editorFlick.bottom
                anchors.right: editorFlick.right
                anchors.margins: 10
                Label {
                    id: lineTxt
                    anchors.centerIn: parent

                    text: "Line: " + txt.text.substring(0, txt.cursorPosition).split("\n").length
                }
            }

            Rectangle {
                id: errorBox
                color: Theme.fillDarkColor
                radius: 10
                height: Math.min(100, errorTxt.height + 20)
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                Flickable {
                    id: flickTxt
                    anchors.fill: parent
                    anchors.margins: 10
                    contentHeight: errorTxt.height
                    contentWidth: errorTxt.width
                    flickableDirection: Flickable.VerticalFlick
                    clip: true

                    Label {
                        id: errorTxt
                        width: flickTxt.width
                        wrapMode: Text.Wrap
                    }
                }

                ScrollDecorator {
                    flickable: flickTxt
                }
            }
        }

        Item {
            id: compItem
        }
    }
}
