import QtQuick
import Nemo
import Nemo.Controls

Item {
    id: shell
    visible: false
    signal accepted()
    signal canceled()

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

    property alias model: selectionListView.model
    property int selectedIndex: -1

    property Component delegate: Component {
        ListViewItemWithActions {
            label: name
            showNext: false
            iconVisible: false
            selected: shell.selectedIndex == index

            onClicked: {
                shell.selectedIndex = index
            }
        }
    }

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
        height: parent.height-buttonArea.height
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

    Label {
        id: heading
        width: parent.width*0.95
        height: Math.max(Theme.itemHeightLarge, implicitHeight)

        anchors{
            top: parent.top
            horizontalCenter: parent.horizontalCenter
        }

        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        font.weight: Theme.fontWeightLarge
        font.pixelSize:  Theme.fontSizeSmall
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    Label {
         id:subLabel
         width: parent.width*0.95
         wrapMode: Text.Wrap
         textFormat: Text.PlainText
         font.weight: Theme.fontWeightMedium
         font.pixelSize:  Theme.fontSizeSmall
         horizontalAlignment: Text.AlignHCenter
         anchors {
             top:heading.bottom
             topMargin: Theme.itemSpacingLarge
             horizontalCenter: shell.horizontalCenter
         }
    }

    ListView{
        id: selectionListView
        width: parent.width
        clip: true
        delegate: shell.delegate

        anchors.top: subLabel.bottom
        anchors.bottom: buttonArea.top

        ScrollDecorator{
            flickable: selectionListView
        }
    }

    Button {
        id: cancel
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
            close()
        }
    }
    Button {
        id: accept
        enabled: shell.selectedIndex >= 0
        width: (parent.width - Theme.itemSpacingSmall * 3) / 2
        height: Theme.itemHeightLarge
        primary: true
        anchors {
            left: cancel.right
            bottom: parent.bottom
            leftMargin: Theme.itemSpacingSmall
            bottomMargin: Theme.itemSpacingSmall
        }
        onClicked: {
            shell.accepted()
            close();
        }
    }
}
