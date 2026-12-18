/****************************************************************************************
**
** Copyright (C) 2013 Lucien Xu <sfietkonstantin@free.fr>
** Copyright (C) 2021-2025 Chupligin Sergey <neochapay@gmail.com>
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
import Nemo.Controls

// Theme.colorToTheme() and Theme.textColorOn() for colors that do not come from the theme, such as the color of a calendar
Page {
    id: root

    headerTools: HeaderToolsLayout {
        showBackButton: true
        title: qsTr("Colors")
    }

    component ColorField: Rectangle {
        width: (colorsColumn.width - Theme.itemSpacingSmall) / 2
        height: Theme.itemHeightMedium
        radius: Theme.itemSpacingExtraSmall / 2

        property alias text: label.text

        Label {
            id: label
            anchors.centerIn: parent
            color: parent.color.a > 0 ? Theme.textColorOn(parent.color) : Theme.textColor
        }
    }

    Flickable {
        id: colorsView
        anchors.fill: parent
        contentHeight: colorsColumn.height + 2 * Theme.itemSpacingLarge

        Column {
            id: colorsColumn
            x: Theme.itemSpacingLarge
            y: Theme.itemSpacingLarge
            width: parent.width - 2 * Theme.itemSpacingLarge
            spacing: Theme.itemSpacingExtraSmall

            Row {
                spacing: Theme.itemSpacingSmall

                ColorField {
                    color: "transparent"
                    text: qsTr("Original")
                }
                ColorField {
                    color: "transparent"
                    text: qsTr("In the theme")
                }
            }

            Repeater {
                model: [
                    "blue", "navy", "#00aeef", "cyan", "teal", "green", "lime", "olive", "yellow", "orange", "brown",
                    "red", "maroon", "pink", "magenta", "purple", "gray", "white", "black"
                ]
                delegate: Row {
                    spacing: Theme.itemSpacingSmall

                    ColorField {
                        color: modelData
                        text: modelData
                    }
                    ColorField {
                        color: {
                            // Read the accent color, so that the binding runs again when the theme changes
                            Theme.accentColor
                            return Theme.colorToTheme(modelData)
                        }
                        text: String(color)
                    }
                }
            }
        }
    }

    ScrollDecorator {
        flickable: colorsView
    }
}
