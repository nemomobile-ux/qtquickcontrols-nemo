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

    // As in TextField: a double tap selects the word under the finger
    TapHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchScreen
        onTapped: function(eventPoint) {
            if (tapCount === 2) {
                Qt.inputMethod.commit()
                control.forceActiveFocus()
                control.cursorPosition = control.positionAt(eventPoint.position.x, eventPoint.position.y)
                control.selectWord()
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
