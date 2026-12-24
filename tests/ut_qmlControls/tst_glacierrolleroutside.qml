// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo.Controls

// A press outside an open roller closes it and does not reach the item below
TestCase {
    id: testCase
    name: "GlacierRollerOutside"
    when: windowShown
    visible: true
    width: 400
    height: 600

    MouseArea {
        id: below
        property int clicks: 0
        y: 500
        width: 400
        height: 100
        onClicked: clicks++
    }

    Component {
        id: rollerComponent
        GlacierRoller {
            id: roller
            width: 400
            model: ["one", "two", "three"]
            delegate: GlacierRollerItem {
                Text {
                    height: roller.itemHeight
                    text: modelData
                }
            }
        }
    }

    function init() {
        below.clicks = 0
    }

    function test_mousePressOutside() {
        const roller = createTemporaryObject(rollerComponent, testCase)
        roller.activated = true
        mouseClick(below)
        verify(!roller.activated)
        compare(below.clicks, 0)
        // The next press goes to the item again
        mouseClick(below)
        compare(below.clicks, 1)
    }

    function test_touchOutside() {
        const roller = createTemporaryObject(rollerComponent, testCase)
        roller.activated = true
        const touch = touchEvent(testCase)
        touch.press(0, below, 200, 50).commit()
        touch.release(0, below, 200, 50).commit()
        verify(!roller.activated)
        compare(below.clicks, 0)
    }
}
