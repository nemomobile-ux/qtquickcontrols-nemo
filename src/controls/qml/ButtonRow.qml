/****************************************************************************************
**
** Copyright (C) 2014 Aleksi Suomalainen <suomalainen.aleksi@gmail.com>
** Copyright (C) 2017-2025 Sergey Chupligin <neochapay@gmail.com>
** Copyright (C) 2017 Eetu Kahelin
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

import QtQuick
import Nemo

Rectangle {
    id: main
    implicitWidth: fixedWidth ? fixedWidth  : childrenRectWidth()
    color: Theme.fillDarkColor
    height: Theme.itemHeightSmall
    property ListModel model: ListModel {}
    property bool enabled: true
    property int currentIndex: -1
    property int fixedWidth
    // The button under the selecter, null when nothing is selected
    property Item selectedButton: null

    function updateSelectedButton() {
        selectedButton = currentIndex >= 0 ? rectangles.itemAt(currentIndex) : null
    }

    onCurrentIndexChanged: updateSelectedButton()

    function childrenRectWidth() {
        var childWidth = 0
        for(var i=0; i < rectangles.count; i++) {
            childWidth = childWidth + rectangles.itemAt(i).width
        }
        return childWidth
    }

    // Selects the button at the position x, if there is one
    function selectAt(x) {
        const button = rowElement.childAt(x, rowElement.height / 2)
        if (button) {
            button.changeIndex()
        }
        // Dragging has moved the selecter and removed its binding
        selecter.x = Qt.binding(() => main.selectedButton ? main.selectedButton.x : 0)
    }

    Image {
        anchors.fill: parent
        visible: !main.enabled
        source: "qrc:///images/disabled-overlay.png"
        fillMode: Image.Tile
    }
    Rectangle{
        id: selecter
        objectName: "selecter"
        anchors.verticalCenter: rowElement.verticalCenter

        height: Theme.itemHeightMedium
        color: Theme.accentColor
        clip: true
        visible: main.selectedButton !== null
        width: main.selectedButton ? main.selectedButton.width : 0
        x: main.selectedButton ? main.selectedButton.x : 0

        Behavior on x {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic}
        }
        Behavior on width {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic}
        }
    }
    MouseArea {
        id:dragArea
        anchors.fill:parent
        enabled: main.enabled
        drag.target: main.enabled ? selecter.visible ? selecter : null : null
        drag.axis: Drag.XAxis
        drag.minimumX: x
        drag.maximumX: main.width - selecter.width
        property int inBoundsX
        hoverEnabled: true
        onReleased: {
            if(inBoundsX > -1) {
                if(mouseX < drag.minimumX)
                    main.selectAt(inBoundsX)
                else if (mouseX > drag.maximumX+selecter.width)
                    main.selectAt(inBoundsX+selecter.width)
                else main.selectAt(mouseX)
            }
        }
        onClicked: {
            inBoundsX = -1
            main.selectAt(mouseX)
        }
        onPositionChanged: if(mouseX>=drag.minimumX && mouseX <= drag.maximumX) inBoundsX = mouseX
    }

    Row {
        id: rowElement
        Repeater {
            id: rectangles
            model: main.model
            // The buttons are created after the start value of currentIndex is set
            onItemAdded: main.updateSelectedButton()
            onItemRemoved: Qt.callLater(main.updateSelectedButton)
            delegate: Rectangle {
                id: rowItem
                objectName: "button" + index
                height: Theme.itemHeightSmall
                width: main.fixedWidth ? (main.fixedWidth/main.model.count) : (text.width+(text.width/name.length*2))
                color: "transparent"
                function changeIndex() { main.currentIndex = index}
                Label {
                    id: text
                    text: name
                    height: parent.height
                    elide:Text.ElideNone
                    anchors.centerIn: parent

                    Component.onCompleted: {
                        width = paintedWidth
                    }
                    font.weight: main.currentIndex == index ? Theme.fontWeightLarge : Theme.fontWeightMedium

                }
            }
        }
    }
}
