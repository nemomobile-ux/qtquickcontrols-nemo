// SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
// SPDX-License-Identifier: LGPL-2.1-or-later

import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// A theme icon is white; IconButton asks for it in the text color of the theme, so it shows on a light background
TestCase {
    id: testCase
    name: "IconButtonColor"
    when: windowShown
    visible: true
    width: 100
    height: 100

    Component {
        id: buttonComponent
        IconButton {}
    }

    function test_themeIconInTextColor() {
        const button = createTemporaryObject(buttonComponent, testCase, {source: "image://theme/gear"})
        compare(button.background.source.toString(), "image://theme/gear?" + Theme.textColor)
    }

    function test_givenColorKept() {
        const button = createTemporaryObject(buttonComponent, testCase, {source: "image://theme/gear?#ff0000"})
        compare(button.background.source.toString(), "image://theme/gear?#ff0000")
    }

    function test_pressedInHighlightColor() {
        const button = createTemporaryObject(buttonComponent, testCase, {source: "image://theme/gear",
                                                                       highlighted: true})
        compare(button.background.source.toString(), "image://theme/gear?" + Theme.accentColor)
    }
}
