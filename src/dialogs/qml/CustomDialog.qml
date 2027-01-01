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
    // Theme icons are painted in the text color, as in QueryDialog
    property bool iconColorized: true
    property list<Item> content;

    property real bgOpacity: 1;

    // True while the dialog slides down after close()
    property bool closing: false

    y: visible && !closing ? 0 : height

    Behavior on y {
        enabled: Theme.windowAnimation
        NumberAnimation {
            duration: 200
        }
    }

    onYChanged: {
        if (closing && y >= height) {
            visible = false
        }
    }

    onVisibleChanged: {
        if (!visible) {
            closing = false
        }
    }

    z: 999

    property string icon: ""
    property bool inline: true

    function open(){
        shell.closing = false
        shell.visible = true
    }

    function close(){
        if (!shell.visible) {
            return
        }
        // Nothing to slide when the dialog has not moved up yet, or with the window animation off
        if (shell.y >= shell.height || !Theme.windowAnimation) {
            shell.visible = false
            return
        }
        shell.closing = true
    }

    // Keeps taps away from the page below, also while the dialog slides; away from the buttons while it closes
    MouseArea {
        y: -shell.y
        z: shell.closing ? 1 : 0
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
                // A plain path is a file, not a path in the resources of this plugin
                readonly property string file: shell.icon.startsWith("/") ? "file://" + shell.icon : shell.icon
                source: shell.iconColorized && shell.icon.startsWith("image://theme/")
                        ? shell.icon + "?" + Theme.textColor : icon.file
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
            textFormat: Text.PlainText
        }

        Label {
            id:subLabel
            width: parent.width
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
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
