// SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// At a large scale (Display > Scaling 2) the values of a closed roller are as wide as the roller: they get an
// ellipsis, and the arrow that opens the roller stays in view
TestCase {
    id: testCase
    name: "GlacierRollerLongText"
    when: windowShown
    visible: true
    width: 400
    height: 400

    Component {
        id: rollerComponent
        GlacierRoller {
            id: roller
            property real textSize: 20
            width: 400
            model: ["a short value", "a long value that is much wider than the roller at this font size"]
            delegate: GlacierRollerItem {
                Text {
                    objectName: "value" + index
                    height: roller.itemHeight
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: roller.textSize
                    text: modelData
                }
            }
        }
    }

    function findByName(item, name) {
        if (item.objectName === name) {
            return item
        }
        for (let i = 0; i < item.children.length; i++) {
            const found = findByName(item.children[i], name)
            if (found !== null) {
                return found
            }
        }
        return null
    }

    function findArrow(item) {
        if (item.source !== undefined && item.source.toString().includes("glacierroller-icon-arrow-down.svg") && item.visible) {
            return item
        }
        for (let i = 0; i < item.children.length; i++) {
            const found = findArrow(item.children[i])
            if (found !== null) {
                return found
            }
        }
        return null
    }

    // The right edge of an item in the coordinates of the roller
    function rightEdge(item, roller) {
        return item.mapToItem(roller, item.width, 0).x
    }

    function test_longValue() {
        const roller = createTemporaryObject(rollerComponent, testCase, { currentIndex: 1 })
        let value = null
        tryVerify(function() { value = findByName(roller, "value1"); return value !== null })
        let arrow = null
        tryVerify(function() { arrow = findArrow(roller); return arrow !== null && arrow.width > 0 })
        wait(200)
        verify(value.implicitWidth > roller.width)
        verify(value.truncated)
        verify(rightEdge(value, roller) < arrow.mapToItem(roller, 0, 0).x)
        verify(rightEdge(arrow, roller) <= roller.width)
    }

    // A value that fits in the roller next to its arrow is shown whole
    function test_valueThatFits() {
        const roller = createTemporaryObject(rollerComponent, testCase, { currentIndex: 0 })
        let value = null
        tryVerify(function() { value = findByName(roller, "value0"); return value !== null })
        // Wider than the old roller (its width less itemWidthSmall), narrower than the roller less the arrow
        roller.textSize = Math.floor(roller.textSize * (roller.width - Theme.itemWidthSmall + 20) / value.implicitWidth)
        let arrow = null
        tryVerify(function() { arrow = findArrow(roller); return arrow !== null && arrow.width > 0 })
        wait(200)
        verify(value.implicitWidth > roller.width - Theme.itemWidthSmall)
        verify(value.implicitWidth < roller.width - arrow.width * 3)
        verify(!value.truncated)
        compare(value.width, value.implicitWidth)
        const view = value.parent.parent.parent
        verify(rightEdge(arrow, roller) <= rightEdge(view, roller))
    }
}
