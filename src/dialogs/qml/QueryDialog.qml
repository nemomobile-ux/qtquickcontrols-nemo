import QtQuick
import Nemo
import Nemo.Controls

Item {
    id: shell
    visible: false
    signal accepted()
    signal canceled()
    signal selected()
    property alias cancelText: cancel.text
    property alias acceptText: accept.text
    property alias headingText: heading.text
    property alias subLabelText: subLabel.text

    property real bgOpacity: 1;

    // True while the dialog slides down after close()
    property bool closing: false

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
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
    // Theme icons are painted in the text color; the FontAwesome icons of the glacier theme are black
    property bool iconColorized: true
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
        // One third of the window, more for a long text
        height: inline ? Math.min(parent.height - buttonArea.height,
                                  Math.max((parent.height - buttonArea.height) / 3,
                                           heading.height + subLabel.anchors.topMargin + subLabel.height + 2 * Theme.itemSpacingLarge))
                       : parent.height - buttonArea.height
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

    Image{
        id: icon
        // A plain path is a file, not a path in the resources of this plugin
        readonly property string file: shell.icon.startsWith("/") ? "file://" + shell.icon : shell.icon
        source: shell.iconColorized && shell.icon.startsWith("image://theme/") ? shell.icon + "?" + Theme.textColor
                                                                             : icon.file
        width: Theme.itemHeightMedium
        height: width
        anchors{
            top: shell.top
            topMargin: Theme.itemSpacingHuge
            horizontalCenter: shell.horizontalCenter
        }
        visible: shell.icon != "" && !inline
        fillMode: Image.PreserveAspectCrop
    }

    Label {
        id: heading
        width: parent.width*0.95
        anchors{
            centerIn: shadow
            // The heading and the text below it are centered together
            verticalCenterOffset: subLabel.text !== "" ? -(subLabel.anchors.topMargin + subLabel.height) / 2 : 0
        }
        horizontalAlignment: Text.AlignHCenter
        font.weight: Theme.fontWeightLarge
        font.pixelSize:  inline ? Theme.fontSizeTiny : Theme.fontSizeSmall
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    Label {
         id:subLabel
         width: parent.width*0.95
         wrapMode: Text.Wrap
         textFormat: Text.PlainText
         font.weight: Theme.fontWeightMedium
         font.pixelSize:  inline ? Theme.fontSizeTiny : Theme.fontSizeSmall
         horizontalAlignment: Text.AlignHCenter
         anchors {
             top:heading.bottom
             topMargin: inline ? Theme.itemSpacingSmall : Theme.itemSpacingLarge
             horizontalCenter: shell.horizontalCenter
         }
    }

    Button {
        id: cancel
        // A dialog with only acceptText has no cancel button
        visible: text !== ""
        width: (parent.width - Theme.itemSpacingSmall * 3) / 2
        height: Theme.itemHeightLarge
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
        width: cancel.visible ? (parent.width - Theme.itemSpacingSmall * 3) / 2 : parent.width - Theme.itemSpacingSmall * 2
        height: Theme.itemHeightLarge
        primary: true
        anchors {
            left: cancel.visible ? cancel.right : parent.left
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
