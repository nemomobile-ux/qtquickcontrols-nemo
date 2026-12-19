import QtQuick
import QtQuick.Controls.Basic
import QtTest

import Nemo
import Nemo.Controls

Item {
    id: root

    width: 720
    height: 200

    Component {
        id: tabBarComponent
        TabBar {
            width: root.width
            TabButton { text: "one" }
            TabButton { text: "two" }
            TabButton { text: "three" }
        }
    }

    TestCase {
        name: "TabBar"
        when: windowShown

        // The buttons touch each other: before, the 1 pixel spacing of the Basic style showed its light background
        // as a line between two buttons, and the line moved while the page slid in
        function test_noLinesBetweenButtons() {
            const bar = createTemporaryObject(tabBarComponent, root)
            waitForRendering(bar)
            const image = grabImage(bar)
            // Above the texts and below the top edge the whole row has the background colour
            const y = 2
            for (let x = 0; x < bar.width; x++) {
                verify(Qt.colorEqual(image.pixel(x, y), Theme.backgroundColor),
                       "pixel at x " + x + " is " + image.pixel(x, y) + ", not " + Theme.backgroundColor)
            }
            const last = bar.itemAt(2)
            compare(last.x + last.width, bar.width)
        }
    }
}
