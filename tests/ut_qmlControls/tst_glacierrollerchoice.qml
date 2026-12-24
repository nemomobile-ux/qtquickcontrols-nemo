// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo.Controls

// glacier-settings loads a theme on each currentIndex change: an open roller changes it only when it stops or closes
TestCase {
    id: testCase
    name: "GlacierRollerChoice"
    when: windowShown
    visible: true
    width: 400
    height: 600

    Component {
        id: rollerComponent
        GlacierRoller {
            id: roller
            width: 400
            currentIndex: 0
            model: ["zero", "one", "two", "three", "four", "five", "six"]
            delegate: GlacierRollerItem {
                Text {
                    height: roller.itemHeight
                    text: modelData
                }
            }
        }
    }

    SignalSpy {
        id: indexSpy
        signalName: "currentIndexChanged"
    }

    SignalSpy {
        id: selectSpy
        signalName: "select"
    }

    function findView(item) {
        for (let i = 0; i < item.children.length; i++) {
            if (item.children[i].pathItemCount !== undefined) {
                return item.children[i]
            }
        }
        return null
    }

    function openRoller() {
        const roller = createTemporaryObject(rollerComponent, testCase)
        indexSpy.clear()
        selectSpy.clear()
        indexSpy.target = roller
        selectSpy.target = roller
        roller.activated = true
        tryCompare(findView(roller), "height", roller.itemHeight * roller.activateSize)
        return roller
    }

    function test_itemsPassingByAreNotTaken() {
        const roller = openRoller()
        const view = findView(roller)
        view.currentIndex = 1
        view.currentIndex = 2
        view.currentIndex = 3
        compare(indexSpy.count, 0)
        compare(roller.currentIndex, 0)
        compare(roller.highlightedIndex, 3)

        roller.activated = false
        compare(roller.currentIndex, 3)
        compare(indexSpy.count, 1)
        compare(selectSpy.count, 1)
        compare(selectSpy.signalArguments[0][0], 3)
    }

    function test_dragTakesTheItemOnce() {
        const roller = openRoller()
        const view = findView(roller)
        mouseDrag(view, view.width / 2, view.height - 10, 0, -2.5 * roller.itemHeight, Qt.LeftButton, Qt.NoModifier, 20)
        tryVerify(function() { return !view.moving })
        compare(indexSpy.count, 1)
        verify(roller.currentIndex > 0)
        compare(roller.currentIndex, view.currentIndex)
    }

    function test_tapTakesTheItem() {
        const roller = openRoller()
        const view = findView(roller)
        // The middle row is the current item; the row below it is the next one
        mouseClick(view, view.width / 2, view.height / 2 + roller.itemHeight)
        tryCompare(roller, "activated", false)
        compare(roller.currentIndex, 1)
        compare(indexSpy.count, 1)
        compare(selectSpy.count, 1)
    }
}
