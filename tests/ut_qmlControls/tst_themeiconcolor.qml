// SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
// SPDX-License-Identifier: LGPL-2.1-or-later

import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// Theme icons are white files: controls ask for them in the text color, so they show in a light theme too
TestCase {
    id: testCase
    name: "ThemeIconColor"
    when: windowShown
    visible: true
    width: 360
    height: 400

    Component {
        id: actionComponent
        ActionButton {
            height: 50
        }
    }

    Component {
        id: datePickerComponent
        DatePicker {
            width: 360
            height: 400
        }
    }

    // The Image child that shows the given icon, with or without a color after "?"
    function iconImage(item, icon) {
        for (const child of item.children) {
            if (child.source !== undefined && child.source.toString().startsWith(icon)) {
                return child
            }
            const image = iconImage(child, icon)
            if (image) {
                return image
            }
        }
        return null
    }

    function test_actionButton_data() {
        return [
            {tag: "theme icon", icon: "image://theme/trash", source: "image://theme/trash?" + Theme.textColor},
            {tag: "given color", icon: "image://theme/trash?#ff0000", source: "image://theme/trash?#ff0000"},
            {tag: "file", icon: "file:///tmp/picture.png", source: "file:///tmp/picture.png"}
        ]
    }

    function test_actionButton(data) {
        const button = createTemporaryObject(actionComponent, testCase, {iconSource: data.icon})
        compare(iconImage(button, data.icon).source.toString(), data.source)
    }

    function test_datePickerArrows_data() {
        return [
            {tag: "left", icon: "image://theme/caret-left"},
            {tag: "right", icon: "image://theme/caret-right"}
        ]
    }

    function test_datePickerArrows(data) {
        const picker = createTemporaryObject(datePickerComponent, testCase)
        compare(iconImage(picker, data.icon).source.toString(), data.icon + "?" + Theme.textColor)
    }
}
