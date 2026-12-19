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
    property var newItem

    headerTools: HeaderToolsLayout {
        showBackButton: true;
        title: qsTr("Live Coding Arena")
    }

    // Shows the example snippet
    Component.onCompleted: btn.clicked()

    SplitView {
        anchors.fill: parent
        orientation: root.isPortrait ? Qt.Vertical : Qt.Horizontal

        //If we don't wrap ColumnLayout in an Item, the split view doesn't work :/
        Item {
            SplitView.preferredWidth: root.width / 2
            SplitView.preferredHeight: root.height / 2

            Button {
                id: btn
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                text:  qsTr("Update LiveItem")
                onClicked: {
                    txt.qmlError = false
                    try {
                        newItem = Qt.createQmlObject(txt.text, compItem, "LiveCodingItem")
                    }
                    catch (err) {
                        txt.qmlError = true
                        errorTxt.text = ""
                        for (var i=0; i<err.qmlErrors.length; i++) {
                            var errorString = "Line " + err.qmlErrors[i].lineNumber + ": " +
                                    err.qmlErrors[i].message + "\n"
                            errorTxt.text += errorString
                        }
                    }

                    if (!txt.qmlError) errorTxt.text = "No errors"

                    if (oldItem) oldItem.destroy()

                    if (newItem) {
                        oldItem = newItem
                    }
                }
            }

            TextArea {
                id: txt
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: btn.bottom
                anchors.bottom: errorBox.top
                wrapMode: TextEdit.Wrap
                textFormat: Text.PlainText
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
                property int oldCursorPosition: 0
                property int currentLine: 0
                onCursorPositionChanged: {
                    //------->VERY INEFFICIENT...But it works for our case, see TODO few lines below
                    txt.currentLine = 1 + txt.countNewLinesBetween(0, txt.cursorPosition)
                }

                //this is to avoid updating line count too often
                //
                //------->TODO: Unfortunately this solution doesn't work in the case the user deletes text
                //as we would need a way to diff old and new text, and see the delta of newlines
                //Timer {
                //    id: lineUpdateTimer
                //    running: false
                //    interval: 200
                //    onTriggered: {
                //        if (txt.oldCursorPosition <= txt.cursorPosition) {
                //            txt.currentLine += txt.countNewLinesBetween(txt.oldCursorPosition, txt.cursorPosition)
                //        } else {
                //            txt.currentLine -= txt.countNewLinesBetween(txt.cursorPosition, txt.oldCursorPosition)
                //        }
                //       txt.oldCursorPosition = txt.cursorPosition
                //    }
                //}

                function countNewLinesBetween(start, end) {
                    var newLinesFound = 0;
                    if (start > end) {
                        console.log("Updating line count with wrong parameters")
                        return
                    }
                    if (start === end) {
                        return newLinesFound
                    }
                    for (var i=start; i < end; i++) {
                        if (txt.text[i] == "\n") newLinesFound++
                    }
                    return newLinesFound
                }

                Rectangle {
                    color: Theme.fillDarkColor
                    radius: 5
                    width: lineTxt.width + 20
                    height: lineTxt.height + 20
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: 10
                    Label {
                        id: lineTxt
                        anchors.centerIn: parent

                        text: "Line: " + txt.currentLine
                    }
                }
            }

            Rectangle {
                id: errorBox
                color: Theme.fillDarkColor
                radius: 10
                height: 100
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
            }
        }

        Item {
            id: compItem
        }
    }
}
