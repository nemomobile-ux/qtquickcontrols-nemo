import QtQuick
import QtTest

import Nemo
import Nemo.Controls

Item {
    id: root

    width: 480
    height: 720

    Component {
        id: buttonComponent
        Button {}
    }

    TestCase {
        name: "Button"
        when: windowShown

        // The text of the label, not its shadow
        function label(button) {
            return findText(button.contentItem, button.text)
        }

        function findText(item, text) {
            let found = null
            for (const child of item.children) {
                if (child.text === text && child.elide !== undefined)
                    found = child
                else
                    found = findText(child, text) || found
            }
            return found
        }

        function test_widthFollowsLabel() {
            const shortButton = createTemporaryObject(buttonComponent, root, {text: "OK"})
            const longButton = createTemporaryObject(buttonComponent, root, {text: "Delete all messages"})
            verify(label(shortButton).width >= label(shortButton).implicitWidth)
            verify(label(longButton).width >= label(longButton).implicitWidth)
            verify(longButton.width > shortButton.width)
            compare(shortButton.height, Theme.itemHeightMedium)
        }

        function test_longLabelStaysInside() {
            const button = createTemporaryObject(buttonComponent, root, {text: "A long label in a narrow button", width: 150})
            const text = label(button)
            verify(text.truncated)
            verify(text.mapToItem(button, 0, 0).x >= 0)
            verify(text.mapToItem(button, text.width, 0).x <= button.width)
        }

        function test_twoLines() {
            const button = createTemporaryObject(buttonComponent, root, {text: "First\nSecond"})
            verify(button.height >= label(button).implicitHeight)
            compare(label(button).horizontalAlignment, Text.AlignHCenter)
        }

        function test_sizeWhileHidden() {
            const button = createTemporaryObject(buttonComponent, root, {text: "Delete all messages"})
            const width = button.width
            button.visible = false
            compare(button.implicitWidth, width)
        }

        function test_iconOnly() {
            const button = createTemporaryObject(buttonComponent, root,
                {text: "Settings", display: Button.IconOnly, "icon.source": "image://theme/gear"})
            verify(button.width < 2 * button.height)
            compare(button.height, Theme.itemHeightMedium)
        }
    }
}
