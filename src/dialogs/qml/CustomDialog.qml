import QtQuick

import Nemo
import Nemo.Controls

Item {
    id: shell
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    visible: false
    signal accepted()
    signal canceled()
    signal selected()
    property alias cancelText: cancel.text
    property alias acceptText: accept.text
    property alias acceptEnabled: accept.enabled
    property alias headingText: heading.text
    property alias subLabelText: subLabel.text
    property bool iconColorized
    property list<Item> content;

    property real bgOpacity: 1;

    y: visible ? 0 : parent.height

    Behavior on y {
        NumberAnimation {
            duration: 200
        }
    }

    z: 999

    property string icon: ""
    property bool inline: true

    function open(){
        shell.visible = true
    }

    function close(){
        shell.visible = false
    }

    // Keeps taps away from the page below, also while the dialog slides in
    MouseArea {
        y: -shell.y
        width: parent.width
        height: parent.height
    }

    Rectangle {
        id: shadow
        width: parent.width
        height: inline ? (parent.height-buttonArea.height)/2 : parent.height-buttonArea.height
        opacity: shell.bgOpacity
        color: Theme.backgroundColor
        anchors.bottom: buttonArea.top
    }

    // The same background behind the buttons, they have round corners
    Rectangle {
        id: buttonArea
        width: parent.width
        height: Theme.itemHeightLarge + Theme.itemSpacingSmall * 2
        opacity: shell.bgOpacity
        color: Theme.backgroundColor
        anchors.bottom: parent.bottom
    }

    Column {
        anchors.fill: inline ? shadow : parent
        anchors.margins: Theme.itemSpacingMedium
        spacing: inline ? Theme.itemSpacingSmall : Theme.itemSpacingHuge

        Item {
            width: parent.width
            height: Theme.itemSpacingHuge
            visible: shell.icon !== "" && !shell.inline

            Image {
                id: icon
                objectName: "dialogIcon"
                source: shell.icon + ( shell.iconColorized ? "?" + Theme.textColor : "" )
                width: Theme.itemHeightMedium
                height: width
                anchors{
                    horizontalCenter: parent.horizontalCenter
                }
                fillMode: Image.PreserveAspectCrop
            }
        }

        Label {
            id: heading
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.weight: Theme.fontWeightLarge
            font.pixelSize:  inline ? Theme.fontSizeTiny : Theme.fontSizeSmall
            wrapMode: Text.Wrap
        }

        Label {
            id:subLabel
            width: parent.width
            wrapMode: Text.Wrap
            font.weight: Theme.fontWeightMedium
            font.pixelSize:  inline ? Theme.fontSizeTiny : Theme.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
        }

        Item {
            children: content
            width: parent.width
            height: childrenRect.height
        }

    }

    Button {
        id: cancel
        height: Theme.itemHeightLarge
        width: (parent.width - Theme.itemSpacingSmall * 3) / 2
        anchors {
            left: parent.left
            bottom: parent.bottom
            leftMargin: Theme.itemSpacingSmall
            bottomMargin: Theme.itemSpacingSmall
        }
        onClicked: {
            shell.canceled()
            shell.selected()
            close()
        }
    }
    Button {
        id: accept
        height: Theme.itemHeightLarge
        width: (parent.width - Theme.itemSpacingSmall * 3) / 2
        primary: true
        anchors {
            left: cancel.right
            bottom: parent.bottom
            leftMargin: Theme.itemSpacingSmall
            bottomMargin: Theme.itemSpacingSmall
        }
        onClicked: {
            shell.accepted()
            shell.selected()
            close();
        }
    }


}
