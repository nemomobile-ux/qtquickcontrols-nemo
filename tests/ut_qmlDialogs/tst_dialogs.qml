import QtQuick
import QtTest

import Nemo
import Nemo.Controls
import "../../src/dialogs/qml"

Item {
    id: root

    width: 360
    height: 720

    MouseArea {
        id: page

        property int clickCount: 0

        anchors.fill: parent
        onClicked: clickCount++
    }

    Component {
        id: simpleComponent
        Dialog { acceptText: "OK" }
    }

    Component {
        id: queryComponent
        QueryDialog { acceptText: "OK"; cancelText: "Cancel" }
    }

    Component {
        id: customComponent
        CustomDialog { acceptText: "OK"; cancelText: "Cancel" }
    }

    Component {
        id: selectionComponent
        SelectionDialog {
            acceptText: "OK"
            cancelText: "Cancel"
            model: ListModel {
                ListElement { name: "one" }
                ListElement { name: "two" }
            }
        }
    }

    TestCase {
        name: "Dialogs"
        when: windowShown

        function dialogs_data() {
            return [
                {tag: "Dialog", component: simpleComponent},
                {tag: "QueryDialog", component: queryComponent},
                {tag: "CustomDialog", component: customComponent},
                {tag: "SelectionDialog", component: selectionComponent}
            ]
        }

        // The button at the bottom right of the dialog
        function acceptButton(dialog) {
            return dialog.childAt(dialog.width - 5, dialog.height - 5)
        }

        function test_hiddenUntilOpen_data() { return dialogs_data() }

        function test_hiddenUntilOpen(data) {
            const dialog = createTemporaryObject(data.component, root)
            verify(!!dialog)
            compare(dialog.visible, false)
            dialog.open()
            compare(dialog.visible, true)
        }

        function test_tapDoesNotReachPage_data() { return dialogs_data() }

        function test_tapDoesNotReachPage(data) {
            const dialog = createTemporaryObject(data.component, root)
            dialog.open()
            page.clickCount = 0
            mouseClick(root, root.width / 2, 5)
            mouseClick(root, root.width / 2, root.height * 0.8)
            compare(page.clickCount, 0)
            compare(dialog.visible, true)
        }

        function test_customDialogIcon_data() {
            return [
                {tag: "icon", inline: false, icon: "image://theme/info", visible: true},
                {tag: "inline", inline: true, icon: "image://theme/info", visible: false},
                {tag: "no icon", inline: false, icon: "", visible: false}
            ]
        }

        function test_customDialogIcon(data) {
            const dialog = createTemporaryObject(customComponent, root, {inline: data.inline, icon: data.icon})
            dialog.open()
            compare(findChild(dialog, "dialogIcon").visible, data.visible)
        }

        function test_selectionNeedsChoice() {
            const dialog = createTemporaryObject(selectionComponent, root)
            dialog.open()
            compare(acceptButton(dialog).enabled, false)
            dialog.selectedIndex = 1
            compare(acceptButton(dialog).enabled, true)
        }
    }
}
