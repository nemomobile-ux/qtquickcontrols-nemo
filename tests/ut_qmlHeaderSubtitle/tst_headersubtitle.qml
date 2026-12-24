import QtQuick
import QtQuick.Controls
import QtTest

import Nemo
import Nemo.Controls

TestCase {
    id: testCase
    name: "HeaderSubtitle"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            width: 400
            height: 800
            visible: true
            _screenOrientation: Qt.PortraitOrientation
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "Helena Svensson"
                }
            }
        }
    }

    function createWindow(orientation) {
        var window = createTemporaryObject(windowComponent, testCase)
        verify(!!window, "Object exists")
        window._screenOrientation = orientation
        tryCompare(window, "isUiPortrait", orientation === Qt.PortraitOrientation, 2000)
        waitForRendering(window.contentItem)
        wait(600)
        return window
    }

    function layoutOf(window) {
        var layout = window.pageStack.currentItem.headerTools
        verify(!!layout, "HeaderToolsLayout exists")
        return layout
    }

    // The visible texts of the layout, as the header shows them
    function visibleTexts(layout) {
        var texts = []
        for (let i = 0; i < layout.children.length; i++) {
            const child = layout.children[i]
            if (child.visible && child.hasOwnProperty("text") && child.hasOwnProperty("elide")) {
                texts.push(child)
            }
        }
        return texts
    }

    function textItem(layout, text) {
        var texts = visibleTexts(layout)
        for (let i = 0; i < texts.length; i++) {
            if (texts[i].text === text) {
                return texts[i]
            }
        }
        return null
    }

    function orientations_data() {
        return [
            {tag: "portrait", orientation: Qt.PortraitOrientation},
            // The header is turned by -90 degrees in landscape
            {tag: "landscape", orientation: Qt.LandscapeOrientation}
        ]
    }

    function test_withoutSubtitle_data() {
        return orientations_data()
    }

    // No subtitle: the header looks as before, one line in the middle
    function test_withoutSubtitle(data) {
        var window = createWindow(data.orientation)
        var layout = layoutOf(window)
        compare(layout.subtitle, "")
        compare(visibleTexts(layout).length, 1)
        var title = textItem(layout, "Helena Svensson")
        verify(!!title, "title shown")
        fuzzyCompare(title.y + title.height / 2, layout.height / 2, 1)
        compare(title.font.pixelSize, Theme.fontSizeLarge)
    }

    function test_withSubtitle_data() {
        return orientations_data()
    }

    // Title and subtitle: two lines inside the header, one under the other
    function test_withSubtitle(data) {
        var window = createWindow(data.orientation)
        var layout = layoutOf(window)
        var titleBefore = textItem(layout, "Helena Svensson")
        var titleX = titleBefore.x
        var titleWidth = titleBefore.width
        layout.subtitle = "Home: +46 8 555 012 34"
        waitForRendering(window.contentItem)

        compare(visibleTexts(layout).length, 2)
        var title = textItem(layout, "Helena Svensson")
        var subtitle = textItem(layout, "Home: +46 8 555 012 34")
        verify(!!title, "title shown")
        verify(!!subtitle, "subtitle shown")
        verify(subtitle.font.pixelSize < title.font.pixelSize, "subtitle is smaller")
        verify(title.y >= 0, "title top " + title.y + " inside the header")
        verify(title.y + title.height <= subtitle.y + 0.5, "subtitle under the title")
        verify(subtitle.y + subtitle.height <= layout.height + 0.5,
               "subtitle bottom " + (subtitle.y + subtitle.height) + " inside the header " + layout.height)
        compare(subtitle.x, titleX)
        compare(subtitle.width, titleWidth)
        // The two lines are centred together
        fuzzyCompare(title.y, layout.height - subtitle.y - subtitle.height, 1)

        // A long subtitle is cut, not drawn over the tools
        layout.subtitle = "Work: +46 8 555 012 34 extension 1234 reception desk second floor building B"
        waitForRendering(window.contentItem)
        subtitle = visibleTexts(layout).filter(function(item) { return item !== title })[0]
        compare(subtitle.width, titleWidth)
        verify(subtitle.truncated, "long subtitle elided")

        // Back to no subtitle: the title is in the middle again
        layout.subtitle = ""
        waitForRendering(window.contentItem)
        compare(visibleTexts(layout).length, 1)
        fuzzyCompare(title.y + title.height / 2, layout.height / 2, 1)
    }
}
