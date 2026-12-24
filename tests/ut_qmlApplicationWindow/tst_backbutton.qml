import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "BackButton"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            initialPage: Page {
            }
        }
    }

    Component {
        id: pageComponent
        Page {
            id: clickablePage
            property int clicks: 0
            headerTools: HeaderToolsLayout {
                showBackButton: true
                title: "Second"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: clickablePage.clicks++
            }
        }
    }

    property var window: null
    property var secondPage: null

    function openWindow(width, height) {
        window = windowComponent.createObject(null, {width: width, height: height, visible: true})
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        window.pageStack.push(pageComponent, {})
        tryCompare(window.pageStack, "busy", false)
        tryCompare(window.pageStack, "depth", 2)
        secondPage = window.pageStack.currentItem
        tryVerify(function() { return !window.pageStack.orientationTransitionRunning })
        tryCompare(window.header, "opacity", 1)
        tryCompare(secondPage.headerTools.children[0], "visible", true)
    }

    function cleanup() {
        if (window) {
            window.destroy()
            window = null
        }
    }

    function test_touchAreaInHeader_data() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400}
        ]
    }

    // A tap on the page just beside the back button goes to the page, not back. A tap on the button, also at the page
    // side of the bar, goes back.
    function test_touchAreaInHeader(data) {
        openWindow(data.width, data.height)
        var backButton = secondPage.headerTools.children[0]
        var center = backButton.mapToItem(null, backButton.width / 2, backButton.height / 2)
        var stack = window.pageStack.mapToItem(null, 0, 0)
        var beside = window.isUiPortrait ? Qt.point(center.x, stack.y + 2) : Qt.point(stack.x + 2, center.y)
        var bar = window.header.mapToItem(null, 0, 0)
        verify(window.isUiPortrait ? beside.y > bar.y + window.header.height : beside.x > bar.x + window.header.width,
               "The point is on the page")

        mouseClick(window.contentItem, beside.x, beside.y)
        wait(300)
        compare(window.pageStack.depth, 2, "A tap on the page beside the back button stays on the page")
        compare(secondPage.clicks, 1)

        // The button still fills the bar up to the page
        var edge = window.isUiPortrait ? Qt.point(center.x, stack.y - 2) : Qt.point(stack.x - 2, center.y)
        mouseClick(window.contentItem, edge.x, edge.y)
        tryCompare(window.pageStack, "depth", 1)
    }
}
