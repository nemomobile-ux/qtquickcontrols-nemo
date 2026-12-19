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

        function visibleTexts(item) {
            let texts = []
            for (const child of item.children) {
                if (child.paintedHeight > 0 && child.text) {
                    texts.push(child)
                }
                texts = texts.concat(visibleTexts(child))
            }
            return texts
        }

        function test_longTexts_data() {
            return [
                {tag: "Dialog", component: simpleComponent},
                {tag: "QueryDialog", component: queryComponent},
                {tag: "SelectionDialog", component: selectionComponent}
            ]
        }

        // Long texts, as in a translation or at a large scale, stay inside the dialog and do not cover each other
        function test_longTexts(data) {
            const heading = "Do you really want to delete this conversation with all its messages and pictures?"
            const dialog = createTemporaryObject(data.component, root,
                                                 {headingText: heading, subLabelText: heading + " " + heading,
                                                  acceptText: "Delete everything that I have selected now"})
            dialog.open()
            waitForRendering(dialog)
            const buttonTop = root.height - Theme.itemHeightLarge
            let lastBottom = 0
            for (const text of visibleTexts(dialog)) {
                const top = text.mapToItem(root, 0, (text.height - text.paintedHeight) / 2).y
                verify(text.paintedWidth <= text.width + 1, "width of: " + text.text)
                if (text.text.startsWith("Do you")) {
                    verify(top >= lastBottom, "top of: " + text.text)
                    lastBottom = top + text.paintedHeight
                    verify(lastBottom <= buttonTop, "bottom of: " + text.text)
                }
            }
            verify(lastBottom > 0)
        }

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
            return dialog.childAt(dialog.width - Theme.itemSpacingSmall - 5, dialog.height - Theme.itemSpacingSmall - 5)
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

        // The custom dialog slides up from the bottom instead of appearing at once, and fills the page in the end
        function test_customDialogSlidesIn() {
            const dialog = createTemporaryObject(customComponent, root)
            compare(dialog.y, root.height)
            dialog.open()
            verify(dialog.y > 0)
            tryCompare(dialog, "y", 0)
            compare(dialog.width, root.width)
            compare(dialog.height, root.height)
        }
    }
}
