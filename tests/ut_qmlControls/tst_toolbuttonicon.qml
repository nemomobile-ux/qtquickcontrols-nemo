// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// An icon file is painted in the color of the button, like a theme icon
TestCase {
    id: testCase
    name: "ToolButtonIcon"
    when: windowShown
    visible: true
    width: 100
    height: 100

    Component {
        id: buttonComponent
        ToolButton {
            width: 80
            height: 80
            active: true
            iconSource: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40'>"
                        + "<rect width='40' height='40' fill='white'/></svg>"
        }
    }

    function test_fileIconInAccentColor() {
        const button = createTemporaryObject(buttonComponent, testCase)
        tryVerify(function() { return Qt.colorEqual(grabImage(button).pixel(40, 40), Theme.accentColor) }, 2000,
                  "The icon is " + grabImage(button).pixel(40, 40) + ", not " + Theme.accentColor)
    }
}
