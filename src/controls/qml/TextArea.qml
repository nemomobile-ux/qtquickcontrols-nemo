/*
 * You may use this file under the terms of the BSD license as follows:
 *
 * "Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are
 * met:
 *   * Redistributions of source code must retain the above copyright
 *     notice, this list of conditions and the following disclaimer.
 *   * Redistributions in binary form must reproduce the above copyright
 *     notice, this list of conditions and the following disclaimer in
 *     the documentation and/or other materials provided with the
 *     distribution.
 *   * Neither the name of Nemo Mobile nor the names of its contributors
 *     may be used to endorse or promote products derived from this
 *     software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 * "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 * LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
 * A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
 * OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
 * SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 * LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
 * DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
 * THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 * (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 * OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE."
 */

import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

// Multi-line text input with the font, colors and keyboard focus handling of TextField
TextArea {
    id: control
    color: Theme.textColor
    selectedTextColor: Theme.textColor
    selectionColor: Theme.accentColor
    font.pixelSize: Theme.fontSizeMedium
    font.family: Theme.fontFamily
    font.styleName: Theme.fontStyleName
    placeholderTextColor: Theme.fillColor
    wrapMode: TextEdit.Wrap
    selectByMouse: true
    persistentSelection: true

    onActiveFocusChanged: {
        if (activeFocus) {
            NemoFocus.nemoregister(control)
        } else if (NemoFocus.edit === control) {
            NemoFocus.nemoregister(null)
        }
    }

    // As in TextField: a double tap selects the word under the finger, a tap or a long press on the selection or a
    // right click opens the edit menu. A long press elsewhere selects the word and opens the menu at once, also in a
    // read-only text with selectByMouse off, where a drag scrolls the Flickable around it.
    TapHandler {
        id: editMenuHandler
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchScreen
        acceptedButtons: Qt.RightButton | Qt.LeftButton
        property int selectionStartAtPress: 0
        property int selectionEndAtPress: 0
        property bool selectedByLongPress: false
        onPressedChanged: {
            if (pressed) {
                selectionStartAtPress = control.selectionStart
                selectionEndAtPress = control.selectionEnd
                selectedByLongPress = false
            } else if (selectedByLongPress) {
                // TextEdit moves the cursor when a touch ends, which clears the selection of the long press
                const selStart = control.selectionStart
                const selEnd = control.selectionEnd
                Qt.callLater(function() { control.select(selStart, selEnd) })
            }
        }

        // Whether the point was on the selection that existed before the press; below the last line positionAt()
        // gives the end of the text, which is not on it
        function insidePressSelection(position) {
            const pos = control.positionAt(position.x, position.y)
            const rect = control.positionToRectangle(pos)
            return selectionEndAtPress > selectionStartAtPress
                && pos >= selectionStartAtPress
                && pos <= selectionEndAtPress
                && position.y <= rect.y + rect.height
        }

        onLongPressed: {
            control.forceActiveFocus()
            if (insidePressSelection(editMenuHandler.point.position)) {
                control.select(selectionStartAtPress, selectionEndAtPress)
            } else {
                control.cursorPosition = control.positionAt(editMenuHandler.point.position.x,
                                                            editMenuHandler.point.position.y)
                control.selectWord()
            }
            if (control.selectedText.length > 0)
                control.openEditMenu()
            selectedByLongPress = true
        }
        onTapped: function(eventPoint, button) {
            if (button !== Qt.RightButton && tapCount === 2) {
                Qt.inputMethod.commit()
                control.forceActiveFocus()
                control.cursorPosition = control.positionAt(eventPoint.position.x, eventPoint.position.y)
                control.selectWord()
                return
            }

            if (button === Qt.RightButton) {
                control.forceActiveFocus()
                editMenuLoader.active = true
                const menu = editMenuLoader.item as Menu
                menu.popup()
                return
            }

            if (insidePressSelection(eventPoint.position)) {
                control.select(selectionStartAtPress, selectionEndAtPress)
                control.openEditMenu()
            } else if (!control.selectByMouse) {
                // Nothing else clears the selection then
                control.deselect()
            }
        }
    }

    // Opens the edit menu under the end of the selection; the menu takes the focus, which would clear the selection
    function openEditMenu() {
        const selStart = control.selectionStart
        const selEnd = control.selectionEnd
        const endRect = control.positionToRectangle(selEnd)
        editMenuLoader.active = true
        const menu = editMenuLoader.item as Menu
        menu.popup(control, endRect.x, endRect.y + endRect.height + Theme.itemSpacingSmall)
        Qt.callLater(function() { control.select(selStart, selEnd) })
    }

    // Created on first use: most text areas never open it
    Loader {
        id: editMenuLoader
        active: false
        sourceComponent: Component {
            EditMenu {
                editor: control
            }
        }
    }

    // As in TextField: no box, a line under the text
    background: Item {
        implicitHeight: Theme.itemHeightSmall
        implicitWidth: Theme.itemWidthLarge
        opacity: control.enabled ? 1 : 0.6
        Image {
            anchors.fill: parent
            visible: !control.enabled
            source: "qrc:///images/disabled-overlay-inverse.png"
            fillMode: Image.Tile
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.dp(2)
            color: control.readOnly ? Theme.fillDarkColor : Theme.accentColor
        }
    }
}
