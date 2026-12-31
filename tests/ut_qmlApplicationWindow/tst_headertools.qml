import QtQuick
import QtTest

import Nemo.Controls

// Four tools in the header: all of them stay on the screen, in portrait and in landscape
TestCase {
    id: testCase
    name: "HeaderTools"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "Four tools"
                    tools: [
                        ToolButton { iconSource: "image://theme/search" },
                        ToolButton { iconSource: "image://theme/refresh" },
                        ToolButton { iconSource: "image://theme/plus" },
                        ToolButton { iconSource: "image://theme/folder" }
                    ]
                }
            }
        }
    }

    function test_toolsOnScreen_data() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400}
        ]
    }

    function test_toolsOnScreen(data) {
        let window = createTemporaryObject(windowComponent, testCase,
                                           {width: data.width, height: data.height, visible: true})
        tryVerify(function() { return !window.pageStack.orientationTransitionRunning })
        waitForRendering(window.contentItem)
        tryCompare(window.header, "opacity", 1)
        tryVerify(function() { return window.header.width > 0 && window.header.height > 0 })
        compare(window.isUiPortrait, data.tag === "portrait")
        let tools = window.pageStack.currentItem.headerTools.tools
        for (let i = 0; i < tools.length; i++) {
            let topLeft = tools[i].mapToItem(null, 0, 0)
            let bottomRight = tools[i].mapToItem(null, tools[i].width, tools[i].height)
            let left = Math.min(topLeft.x, bottomRight.x)
            let top = Math.min(topLeft.y, bottomRight.y)
            let right = Math.max(topLeft.x, bottomRight.x)
            let bottom = Math.max(topLeft.y, bottomRight.y)
            // Half a pixel off is the rounding of the turned tools in landscape
            verify(left >= -1 && top >= -1 && right <= data.width + 1 && bottom <= data.height + 1,
                   "tool " + i + " at " + left + "," + top + " - " + right + "," + bottom + " is on the screen")
        }
    }
}
