// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// The white arrow of a closed roller is painted in the text color: black in the light orange theme
TestCase {
    id: testCase
    name: "GlacierRollerArrow"
    when: windowShown
    visible: true
    width: 400
    height: 200

    readonly property string orangeTheme: Qt.resolvedUrl("../../src/core/themes/glacier_orange.json").toString().substring(7)
    property string startTheme

    Rectangle {
        anchors.fill: parent
        color: Theme.backgroundColor
    }

    Component {
        id: rollerComponent
        GlacierRoller {
            id: roller
            width: 400
            model: ["one", "two"]
            delegate: GlacierRollerItem {
                Text {
                    height: roller.itemHeight
                    text: modelData
                }
            }
        }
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

    function initTestCase() {
        startTheme = Theme.themePath
    }

    function cleanupTestCase() {
        Theme.loadTheme(startTheme)
    }

    function test_arrowFollowsTheme() {
        verify(Theme.loadTheme(orangeTheme))
        compare(Theme.textColor, "#000000")
        const roller = createTemporaryObject(rollerComponent, testCase)
        let arrow = null
        tryVerify(function() { arrow = findArrow(roller); return arrow !== null && arrow.status === Image.Ready })
        wait(300)
        const center = arrow.mapToItem(testCase, arrow.width / 2, arrow.height / 2)
        const image = grabImage(testCase)
        // The arrow file is 30 % opaque: black on white gives light gray
        fuzzyCompare(image.pixel(Math.round(center.x), Math.round(center.y)), "#b3b3b3", 3)
    }
}
