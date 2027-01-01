/*
 * Copyright (C) 2018-2025 Chupligin Sergey <neochapay@gmail.com>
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
import QtQuick.Shapes 1.5

import Nemo
import Nemo.Controls

Item {
    id: toolsLayoutItem

    anchors.fill: parent

    property alias title: titleTxt.text
    // A second, smaller line under the title; hidden when empty
    property alias subtitle: subtitleTxt.text
    //these have to be initialized when the HeaderToolsLayout is instantiated
    property Header header
    property list<Item> tools
    property list<Item> drawerLevels
    //we'll get rid of this once we'll have the appWindow accessible everywhere
    property bool isUiPortrait: header && header.appWindow.isUiPortrait

    property bool showBackButton: false
    property int toolMeasure: Theme.itemHeightSmall
    height: toolMeasure

    // The header is turned by -90 degrees in landscape: turn the tools back, as the back button
    onToolsChanged: {
        for (var i = 0; i < tools.length; i++) {
            tools[i].rotation = Qt.binding(function() { return isUiPortrait ? 0 : 90 })
        }
    }
    Item {
        id: backButton
        width: opacity ? backButton.height : 0
        height: toolsLayoutItem.height

        anchors{
            leftMargin: Theme.itemSpacingLarge
            //check if Stack.view has already been initialized as well
            verticalCenter: parent.verticalCenter
        }

        rotation: isUiPortrait ? 0 : 90
        // Beside the main menu the menu stands for the first page: no back button on the page chosen in the menu
        visible: showBackButton && header && header.stackView && header.stackView.depth > 1
                 && !(header.stackView.depth === 2 && header.appWindow
                      && header.appWindow.hasOwnProperty("_isSideBySideMainMenuVisible")
                      && header.appWindow._isSideBySideMainMenuVisible())

        Image {
            anchors.centerIn: parent
            height: toolMeasure
            width: height
            fillMode: Image.PreserveAspectFit
            sourceSize.width: width
            sourceSize.height: height
            source: "image://theme/chevron-left?" + Theme.textColor
        }

        MouseArea {
            id: backmouse
            anchors.fill: parent
            // Larger than the button along the bar only: across it the button fills the bar, more would reach the page.
            // The button is turned back upright in landscape, so there the bar runs along its y axis.
            anchors.leftMargin: toolsLayoutItem.isUiPortrait ? -Theme.itemSpacingSmall : 0
            anchors.rightMargin: toolsLayoutItem.isUiPortrait ? -Theme.itemSpacingSmall : 0
            anchors.topMargin: toolsLayoutItem.isUiPortrait ? 0 : -Theme.itemSpacingSmall
            anchors.bottomMargin: toolsLayoutItem.isUiPortrait ? 0 : -Theme.itemSpacingSmall
            onClicked: header && header.stackView && header.stackView.pop()
        }
    }

    Label {
        id: titleTxt
        font.family: Theme.fontFamily
        font.styleName: Theme.fontStyleName
        anchors{
            right: toolButtonsContainer.left
            left: backButton.visible ? backButton.right : parent.left
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: subtitleTxt.visible ? -subtitleTxt.height / 2 : 0
            leftMargin: backButton.visible ? 0 : Theme.itemSpacingLarge
        }
        clip: true
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
    }

    Label {
        id: subtitleTxt
        anchors {
            top: titleTxt.bottom
            left: titleTxt.left
            right: titleTxt.right
        }
        visible: text !== ""
        font.pixelSize: Theme.fontSizeSmall
    }


    Item {
        id: toolButtonsContainer
        anchors{
            right: parent.right
            verticalCenter: parent.verticalCenter
        }

        // Room for every tool: a Row wider than its container ran off the screen at the end of the header
        width: tools ? toolsLayoutItem.height * tools.length : 0
        height: toolsLayoutItem.height

        Row {
            id: toolsRow
            anchors.centerIn: parent
            height: toolButtonsContainer.height
            children: tools
        }
    }
}
