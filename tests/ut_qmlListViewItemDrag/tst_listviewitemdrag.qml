// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "ListViewItemDrag"
    when: windowShown

    // Items 80 px high with two 80 px actions: the actions are 160 px wide.
    Component {
        id: listPage
        Page {
            id: listPageItem
            property alias list: list
            property int clicks: 0
            ListView {
                id: list
                anchors.fill: parent
                model: 30
                delegate: ListViewItemWithActions {
                    property list<Item> buttons: [ActionButton {}, ActionButton {}]
                    height: 80
                    label: "Item " + index
                    showActions: index !== 2
                    actions: index === 1 ? [] : buttons
                    onClicked: listPageItem.clicks++
                }
            }
        }
    }

    Component {
        id: windowComponent
        ApplicationWindow {
            initialPage: Page {}
        }
    }

    property var window: null
    property var page: null

    // The list page is the second page, so the back gesture is enabled.
    function init() {
        window = windowComponent.createObject(null, {width: 400, height: 600, visible: true})
        verify(!!window)
        waitForRendering(window.contentItem)
        page = window.pageStack.push(listPage)
        tryCompare(window.pageStack, "busy", false)
        tryCompare(window.pageStack, "depth", 2)
        wait(200)
    }

    function cleanup() {
        window.destroy()
        window = null
        page = null
    }

    // The moving part of an item, declared last in ListViewItemWithActions
    function listArea(index) {
        let item = page.list.itemAtIndex(index)
        return item.children[item.children.length - 1]
    }

    function itemPoint(index, x) {
        let item = page.list.itemAtIndex(index)
        return item.mapToItem(null, x, item.height / 2)
    }

    // Moves the mouse in 10 px steps from (x, y) by (dx, dy), then holds still and releases.
    function drag(x, y, dx, dy) {
        mousePress(window.contentItem, x, y)
        let steps = Math.max(Math.abs(dx), Math.abs(dy)) / 10
        for (let i = 1; i <= steps; i++) {
            mouseMove(window.contentItem, x + dx * i / steps, y + dy * i / steps, 20, Qt.LeftButton)
        }
        wait(200)
        mouseRelease(window.contentItem, x + dx, y + dy)
    }

    function test_dragOpensAndCloses() {
        let start = itemPoint(0, 200)
        drag(start.x, start.y, 120, 0)
        tryCompare(listArea(0), "x", 160)
        compare(window.pageStack.depth, 2)

        drag(start.x + 160, start.y, -120, 0)
        tryCompare(listArea(0), "x", 0)
        wait(300)
        compare(page.clicks, 0)
    }

    // The item follows the finger and stops at the width of the actions.
    function test_dragFollowsFinger() {
        let start = itemPoint(0, 200)
        mousePress(window.contentItem, start.x, start.y)
        for (let moved = 10; moved <= 190; moved += 10) {
            mouseMove(window.contentItem, start.x + moved, start.y, 20, Qt.LeftButton)
        }
        verify(listArea(0).x > 120 && listArea(0).x <= 160, "x " + listArea(0).x)
        mouseRelease(window.contentItem, start.x + 190, start.y)
        tryCompare(listArea(0), "x", 160)
    }

    // Less than half of the actions width: the item snaps back.
    function test_shortDragSnapsBack() {
        let start = itemPoint(0, 200)
        drag(start.x, start.y, 60, 0)
        tryCompare(listArea(0), "x", 0)
        compare(page.clicks, 0)
    }

    function test_pressAndHoldOpens() {
        let point = itemPoint(0, 200)
        mousePress(window.contentItem, point.x, point.y)
        wait(1200)
        mouseRelease(window.contentItem, point.x, point.y)
        tryCompare(listArea(0), "x", 160)

        // A tap closes the actions, the next tap clicks the item.
        point = itemPoint(0, 300)
        mouseClick(window.contentItem, point.x, point.y)
        tryCompare(listArea(0), "x", 0)
        compare(page.clicks, 0)
        mouseClick(window.contentItem, point.x, point.y)
        compare(page.clicks, 1)
    }

    function test_withoutActionsNoMove_data() {
        return [{tag: "no actions", index: 1}, {tag: "showActions false", index: 2}]
    }

    function test_withoutActionsNoMove(data) {
        let start = itemPoint(data.index, 200)
        mousePress(window.contentItem, start.x, start.y)
        for (let moved = 10; moved <= 150; moved += 10) {
            mouseMove(window.contentItem, start.x + moved, start.y, 20, Qt.LeftButton)
        }
        compare(listArea(data.index).x, 0)
        mouseRelease(window.contentItem, start.x + 150, start.y)
        wait(300)
        compare(listArea(data.index).x, 0)
    }

    function test_verticalFlickScrolls() {
        let start = itemPoint(4, 200)
        drag(start.x, start.y, 0, -200)
        verify(page.list.contentY > 100, "contentY " + page.list.contentY)
        compare(listArea(4).x, 0)
        compare(page.clicks, 0)
    }

    // A drag from the left edge of the page is the back gesture, not an item drag.
    function test_backGestureFromEdge() {
        let start = itemPoint(0, 20)
        drag(start.x, start.y, 250, 0)
        tryCompare(window.pageStack, "depth", 1)
    }
}
