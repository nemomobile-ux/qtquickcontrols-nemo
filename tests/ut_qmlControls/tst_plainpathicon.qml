// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo.Controls
import Nemo.Dialogs

// An icon given as a plain path is a file, as before the controls were compiled into the plugin resources
TestCase {
    id: testCase
    name: "PlainPathIcon"
    when: windowShown
    visible: true
    width: 360
    height: 720

    readonly property string iconPath: Qt.resolvedUrl("nemoicon-left-half.svg").toString().replace("file://", "")

    Component {
        id: listItemComponent
        ListViewItemWithActions {}
    }

    Component {
        id: toolButtonComponent
        ToolButton {}
    }

    Component {
        id: iconButtonComponent
        IconButton {}
    }

    Component {
        id: dialogComponent
        Dialog {}
    }

    Component {
        id: queryDialogComponent
        QueryDialog {}
    }

    Component {
        id: customDialogComponent
        CustomDialog {}
    }

    function iconImage(item) {
        for (const child of item.children.concat(item.background ? [item.background] : [])) {
            if (child.source !== undefined && child.source.toString().includes("nemoicon-left-half.svg")) {
                return child
            }
            const found = iconImage(child)
            if (found) {
                return found
            }
        }
        return null
    }

    function test_plainPath_data() {
        return [
            {tag: "ListViewItemWithActions", component: listItemComponent, property: "icon"},
            {tag: "ToolButton", component: toolButtonComponent, property: "iconSource"},
            {tag: "IconButton", component: iconButtonComponent, property: "source"},
            {tag: "Dialog", component: dialogComponent, property: "icon"},
            {tag: "QueryDialog", component: queryDialogComponent, property: "icon"},
            {tag: "CustomDialog", component: customDialogComponent, property: "icon"}
        ]
    }

    function test_plainPath(data) {
        verify(testCase.iconPath.startsWith("/"))
        const properties = {width: 200, height: 100}
        properties[data.property] = testCase.iconPath
        const item = createTemporaryObject(data.component, testCase, properties)
        tryVerify(function() { return iconImage(item) !== null }, 2000, "No image with the icon")
        const image = iconImage(item)
        verify(image.source.toString().startsWith("file://" + testCase.iconPath), image.source)
        tryCompare(image, "status", Image.Ready)
    }
}
