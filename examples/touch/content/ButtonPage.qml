/****************************************************************************
**
** Copyright (C) 2013 Digia Plc and/or its subsidiary(-ies).
** Contact: http://www.qt-project.org/legal
** Copyright (C) 2021-2025 Chupligin Sergey <neochapay@gmail.com>
**
** This file is part of the Qt Quick Controls module of the Qt Toolkit.
**
** $QT_BEGIN_LICENSE:BSD$
** You may use this file under the terms of the BSD license as follows:
**
** "Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are
** met:
**   * Redistributions of source code must retain the above copyright
**     notice, this list of conditions and the following disclaimer.
**   * Redistributions in binary form must reproduce the above copyright
**     notice, this list of conditions and the following disclaimer in
**     the documentation and/or other materials provided with the
**     distribution.
**   * Neither the name of Digia Plc and its Subsidiary(-ies) nor the names
**     of its contributors may be used to endorse or promote products derived
**     from this software without specific prior written permission.
**
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
** "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
** LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
** A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
** OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
** SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
** LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
** DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
** THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
** OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE."
**
** $QT_END_LICENSE$
**
****************************************************************************/

import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

Page {
    id: root

    headerTools: HeaderToolsLayout {
        showBackButton: false;
        title: qsTr("Buttons (portrait only, no back arrow)")
    }
    allowedOrientations: Qt.PortraitOrientation

    // Every kind of button, enabled and disabled, to compare them in each theme
    ListModel {
        id: variants
        ListElement { name: "Normal"; primary: false; destructive: false; pressed: false; iconSource: ""; iconOnly: false }
        ListElement { name: "With icon"; primary: false; destructive: false; pressed: false; iconSource: "image://theme/gear"; iconOnly: false }
        ListElement { name: "Icon only"; primary: false; destructive: false; pressed: false; iconSource: "image://theme/gear"; iconOnly: true }
        ListElement { name: "Pressed"; primary: false; destructive: false; pressed: true; iconSource: ""; iconOnly: false }
        ListElement { name: "Primary"; primary: true; destructive: false; pressed: false; iconSource: ""; iconOnly: false }
        ListElement { name: "Primary pressed"; primary: true; destructive: false; pressed: true; iconSource: ""; iconOnly: false }
        ListElement { name: "Destructive"; primary: false; destructive: true; pressed: false; iconSource: ""; iconOnly: false }
        ListElement { name: "Destructive pressed"; primary: false; destructive: true; pressed: true; iconSource: ""; iconOnly: false }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.itemSpacingLarge * 2
        clip: true

        Column {
            id: content
            x: Theme.itemSpacingLarge
            y: Theme.itemSpacingLarge
            width: parent.width - Theme.itemSpacingLarge * 2
            spacing: Theme.itemSpacingMedium

            Flow {
                id: themeButtons
                width: parent.width
                spacing: Theme.itemSpacingSmall

                Repeater {
                    model: ["nemo", "glacier_orange", "glacier_purple", "glacier_space"]
                    Button {
                        readonly property string themeFile: "/usr/share/themes/" + modelData + ".json"
                        text: modelData.replace("glacier_", "")
                        primary: Theme.themePath === themeFile
                        onClicked: {
                            if (Theme.loadTheme(themeFile)) {
                                themeError.text = ""
                            } else {
                                themeError.text = qsTr("Can't load the theme %1").arg(themeFile)
                            }
                        }
                    }
                }
            }

            Label {
                id: themeError
                width: parent.width
                wrapMode: Text.Wrap
                visible: text !== ""
            }

            Repeater {
                model: variants

                Row {
                    id: variantRow
                    readonly property bool isPrimary: model.primary
                    readonly property bool isDestructive: model.destructive
                    readonly property bool isPressed: model.pressed
                    readonly property string iconSource: model.iconSource
                    readonly property bool iconOnly: model.iconOnly

                    spacing: Theme.itemSpacingSmall

                    Label {
                        width: Theme.itemWidthSmall * 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        text: model.name
                        elide: Text.ElideRight
                    }

                    Repeater {
                        // The same button enabled and disabled
                        model: [true, false]
                        Button {
                            anchors.verticalCenter: parent.verticalCenter
                            enabled: modelData
                            text: modelData ? qsTr("Enabled") : qsTr("Disabled")
                            primary: variantRow.isPrimary
                            destructive: variantRow.isDestructive
                            // Shown pressed all the time; the others follow the finger
                            down: variantRow.isPressed ? true : undefined
                            icon.source: variantRow.iconSource
                            display: variantRow.iconOnly ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
                        }
                    }
                }
            }

            Label {
                text: qsTr("Sizes and labels")
            }

            Button {
                text: qsTr("Backgrounded")
                backgrounded: true
            }

            Button {
                width: parent.width
                text: qsTr("Full width")
                primary: true
            }

            // Two buttons sharing a row, as in a dialog
            Row {
                width: parent.width
                spacing: Theme.itemSpacingSmall
                Button {
                    width: (parent.width - parent.spacing) / 2
                    text: qsTr("Cancel")
                }
                Button {
                    width: (parent.width - parent.spacing) / 2
                    text: qsTr("Connect")
                    primary: true
                }
            }

            Button {
                width: Theme.itemWidthLarge * 0.75
                text: qsTr("A long label in a narrow button")
            }

            Button {
                width: Theme.itemWidthLarge * 0.75
                text: qsTr("A long label with an icon")
                icon.source: "image://theme/gear"
            }

            Button {
                text: qsTr("First\nSecond line is longer")
            }

            Row {
                spacing: Theme.itemSpacingSmall
                Button {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.itemWidthSmall
                    height: Theme.itemHeightExtraSmall
                    text: qsTr("Small")
                }
                Button {
                    height: Theme.itemHeightHuge * 1.4
                    text: qsTr("Tall")
                }
            }

            Button {
                primary: true
                text: qsTr("Go back")
                onClicked: if (stackView) stackView.pop()
            }
        }
    }
}
