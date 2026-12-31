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
        id: oneButtonQueryComponent
        QueryDialog { acceptText: "OK" }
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

    Component {
        id: spyComponent
        SignalSpy {}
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
            tryCompare(dialog, "y", 0)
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

        // Texts from outside (a network answer, a file name) are not read as markup
        function test_plainText_data() { return dialogs_data() }

        function test_plainText(data) {
            const dialog = createTemporaryObject(data.component, root,
                                                 {headingText: "<i>Heading</i>", subLabelText: "<b>x</b>\nsecond line"})
            dialog.open()
            const texts = visibleTexts(dialog)
            const heading = texts.find(text => text.text === "<i>Heading</i>")
            const subLabel = texts.find(text => text.text === "<b>x</b>\nsecond line")
            compare(subLabel.lineCount, 2)
            compare(subLabel.textFormat, Text.PlainText)
            compare(heading.textFormat, Text.PlainText)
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

        // The image of the dialog that shows the given icon, with or without a color after "?"
        function iconImage(item, icon) {
            for (const child of item.children) {
                if (child.source !== undefined && child.source.toString().startsWith(icon)) {
                    return child
                }
                const image = iconImage(child, icon)
                if (image) {
                    return image
                }
            }
            return null
        }

        function test_queryDialogIcon_data() {
            return [
                {tag: "theme icon", icon: "image://theme/info", colorized: true,
                 source: "image://theme/info?" + Theme.textColor},
                {tag: "not colorized", icon: "image://theme/info", colorized: false, source: "image://theme/info"},
                {tag: "file", icon: "file:///tmp/picture.png", colorized: true, source: "file:///tmp/picture.png"}
            ]
        }

        // A black theme icon is painted in the text color, so it does not vanish on the dark background
        function test_queryDialogIcon(data) {
            const dialog = createTemporaryObject(queryComponent, root,
                                                 {inline: false, icon: data.icon, iconColorized: data.colorized})
            dialog.open()
            const image = iconImage(dialog, data.icon)
            verify(image.visible)
            compare(image.source.toString(), data.source)
        }

        function test_dialogIcon_data() {
            return [
                {tag: "Dialog theme icon", component: simpleComponent, icon: "image://theme/info", colorized: true,
                 source: "image://theme/info?" + Theme.textColor},
                {tag: "Dialog not colorized", component: simpleComponent, icon: "image://theme/info",
                 colorized: false, source: "image://theme/info"},
                {tag: "Dialog file", component: simpleComponent, icon: "file:///tmp/picture.png", colorized: true,
                 source: "file:///tmp/picture.png"},
                {tag: "CustomDialog theme icon", component: customComponent, icon: "image://theme/info",
                 colorized: true, source: "image://theme/info?" + Theme.textColor},
                {tag: "CustomDialog not colorized", component: customComponent, icon: "image://theme/info",
                 colorized: false, source: "image://theme/info"}
            ]
        }

        // A white theme icon is painted in the text color by default, so it does not vanish on a light background
        function test_dialogIcon(data) {
            const dialog = createTemporaryObject(data.component, root, {inline: false, icon: data.icon})
            if (!data.colorized) {
                dialog.iconColorized = false
            }
            dialog.open()
            const image = iconImage(dialog, data.icon)
            verify(image.visible)
            compare(image.source.toString(), data.source)
        }

        function test_selectionNeedsChoice() {
            const dialog = createTemporaryObject(selectionComponent, root)
            dialog.open()
            compare(acceptButton(dialog).enabled, false)
            dialog.selectedIndex = 1
            compare(acceptButton(dialog).enabled, true)
        }

        // A query dialog with only acceptText has one button over the whole width, not an empty cancel button
        function test_queryDialogOneButton() {
            const dialog = createTemporaryObject(oneButtonQueryComponent, root)
            dialog.open()
            tryCompare(dialog, "y", 0)
            const left = dialog.childAt(Theme.itemSpacingSmall + 5, dialog.height - Theme.itemSpacingSmall - 5)
            compare(left, acceptButton(dialog))
            compare(left.text, "OK")
        }

        function test_queryDialogTwoButtons() {
            const dialog = createTemporaryObject(queryComponent, root)
            dialog.open()
            tryCompare(dialog, "y", 0)
            const left = dialog.childAt(Theme.itemSpacingSmall + 5, dialog.height - Theme.itemSpacingSmall - 5)
            compare(left.text, "Cancel")
            compare(acceptButton(dialog).text, "OK")
        }

        // The dialog slides up from the bottom instead of appearing at once, and fills the page in the end
        function test_slidesIn_data() { return dialogs_data() }

        function test_slidesIn(data) {
            const dialog = createTemporaryObject(data.component, root)
            compare(dialog.y, root.height)
            dialog.open()
            verify(dialog.y > 0)
            tryCompare(dialog, "y", 0)
            compare(dialog.width, root.width)
            compare(dialog.height, root.height)
        }

        // The button at the bottom left of the dialog
        function cancelButton(dialog) {
            return dialog.childAt(Theme.itemSpacingSmall + 5, dialog.height - Theme.itemSpacingSmall - 5)
        }

        function closeButtons_data() {
            return [
                {tag: "Dialog accept", component: simpleComponent, button: "accept", signal: "accepted"},
                {tag: "QueryDialog accept", component: queryComponent, button: "accept", signal: "accepted"},
                {tag: "QueryDialog cancel", component: queryComponent, button: "cancel", signal: "canceled"},
                {tag: "CustomDialog accept", component: customComponent, button: "accept", signal: "accepted"},
                {tag: "CustomDialog cancel", component: customComponent, button: "cancel", signal: "canceled"},
                {tag: "SelectionDialog accept", component: selectionComponent, button: "accept", signal: "accepted"},
                {tag: "SelectionDialog cancel", component: selectionComponent, button: "cancel", signal: "canceled"}
            ]
        }

        function test_slidesOut_data() { return closeButtons_data() }

        // A button closes the dialog with a slide down. The signal comes at once and only once: taps on the dialog
        // and on the page below do nothing while it slides.
        function test_slidesOut(data) {
            // Ok of the selection dialog needs a choice
            const properties = data.component === selectionComponent ? {selectedIndex: 0} : {}
            const dialog = createTemporaryObject(data.component, root, properties)
            const spy = createTemporaryObject(spyComponent, root, {target: dialog, signalName: data.signal})
            dialog.open()
            tryCompare(dialog, "y", 0)
            const button = data.button === "accept" ? acceptButton(dialog) : cancelButton(dialog)
            mouseClick(button)
            compare(spy.count, 1)
            verify(dialog.visible)
            // A second tap before the button moves out of the window
            mouseClick(button)
            wait(50)
            verify(dialog.visible)
            verify(dialog.y > 0)
            verify(dialog.y < dialog.height)
            page.clickCount = 0
            mouseClick(root, root.width / 2, 5)
            compare(spy.count, 1)
            compare(page.clickCount, 0)
            tryCompare(dialog, "visible", false)
            compare(dialog.y, dialog.height)
            compare(spy.count, 1)
            mouseClick(root, root.width / 2, 5)
            compare(page.clickCount, 1)
        }

        function test_reopenWhileClosing_data() { return dialogs_data() }

        // open() during the slide down brings the dialog back up
        function test_reopenWhileClosing(data) {
            const dialog = createTemporaryObject(data.component, root)
            dialog.open()
            tryCompare(dialog, "y", 0)
            dialog.close()
            wait(50)
            dialog.open()
            tryCompare(dialog, "y", 0)
            wait(300)
            verify(dialog.visible)
        }

        function test_closeRightAfterOpen_data() { return dialogs_data() }

        // A dialog closed before it moved does not stay open as an invisible tap blocker
        function test_closeRightAfterOpen(data) {
            const dialog = createTemporaryObject(data.component, root)
            dialog.open()
            dialog.close()
            dialog.close()
            tryCompare(dialog, "visible", false)
            page.clickCount = 0
            mouseClick(root, root.width / 2, 5)
            compare(page.clickCount, 1)
        }
    }
}
