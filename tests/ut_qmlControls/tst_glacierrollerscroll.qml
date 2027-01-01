// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo.Controls

// A roller at the bottom of a page scrolls the page when it opens, so that the open roller is shown whole
TestCase {
    id: testCase
    name: "GlacierRollerScroll"
    when: windowShown
    visible: true
    width: 400
    height: 600

    Component {
        id: pageComponent
        Flickable {
            property alias roller: roller
            property alias spacerHeight: spacer.height
            width: 400
            height: 600
            contentHeight: column.height

            Column {
                id: column
                width: 400

                Item {
                    id: spacer
                    width: 400
                    height: 500
                }

                GlacierRoller {
                    id: roller
                    width: 400
                    model: ["one", "two", "three", "four", "five"]
                    delegate: GlacierRollerItem {
                        Text {
                            height: roller.itemHeight
                            text: modelData
                        }
                    }
                }
            }
        }
    }

    function rollerInView(flickable) {
        const top = flickable.roller.mapToItem(flickable, 0, 0).y
        const bottom = flickable.roller.mapToItem(flickable, 0, flickable.roller.height).y
        return top >= 0 && bottom <= flickable.height
    }

    function test_openAtBottom() {
        const flickable = createTemporaryObject(pageComponent, testCase)
        flickable.roller.activated = true
        tryVerify(function() { return rollerInView(flickable) }, 1000, "the open roller ends below the page")
    }

    // A roller that is already in view does not move the page
    function test_openInView() {
        const flickable = createTemporaryObject(pageComponent, testCase, { spacerHeight: 0 })
        flickable.roller.activated = true
        wait(300)
        compare(flickable.contentY, 0)
        verify(rollerInView(flickable))
    }
}
