// SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
// SPDX-License-Identifier: LGPL-2.1-or-later

import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// A Spinner without a size, e.g. centered on a page, is visible; a given size still wins
TestCase {
    id: testCase
    name: "SpinnerSize"
    when: windowShown
    visible: true
    width: 400
    height: 400

    Component {
        id: centeredComponent
        Item {
            anchors.fill: parent
            property alias spinner: spinner
            Spinner {
                id: spinner
                anchors.centerIn: parent
                enabled: true
            }
        }
    }

    Component {
        id: sizedComponent
        Spinner {
            width: 50
            height: 60
        }
    }

    function test_noSize() {
        const page = createTemporaryObject(centeredComponent, testCase)
        compare(page.spinner.width, Theme.itemHeightExtraLarge, "the spinner has no width")
        compare(page.spinner.height, Theme.itemHeightExtraLarge, "the spinner has no height")
        verify(page.spinner.width > 0)
    }

    function test_givenSize() {
        const spinner = createTemporaryObject(sizedComponent, testCase)
        compare(spinner.width, 50)
        compare(spinner.height, 60)
    }
}
