import QtQuick
import QtTest

import Nemo.Controls

Item {
    id: root

    width: 480
    height: 720

    Component {
        id: datePickerComponent
        DatePicker { width: 480 }
    }

    Component {
        id: buttonRowComponent
        ButtonRow {
            width: 480
            model: ListModel {
                ListElement { name: "one" }
                ListElement { name: "two" }
            }
        }
    }

    Component {
        id: emptyButtonRowComponent
        ButtonRow { width: 480 }
    }

    Component {
        id: actionButtonComponent
        Item {
            property alias button: button

            width: 100
            height: 100

            ActionButton { id: button }
        }
    }

    SignalSpy {
        id: clickSpy
        signalName: "clicked"
    }

    TestCase {
        name: "Controls"
        when: windowShown

        function test_monthArrows_data() {
            return [
                {tag: "forward from 31 January", date: new Date(2026, 0, 31), forward: true, month: 1, day: 28},
                {tag: "back from 31 March", date: new Date(2026, 2, 31), forward: false, month: 1, day: 28},
                {tag: "forward from 31 December", date: new Date(2026, 11, 31), forward: true, month: 0, day: 31},
                {tag: "back from 15 January", date: new Date(2026, 0, 15), forward: false, month: 11, day: 15}
            ]
        }

        function test_monthArrows(data) {
            const picker = createTemporaryObject(datePickerComponent, root)
            picker.selectedDate = data.date
            mouseClick(picker, data.forward ? picker.width - 30 : 30, 30)
            compare(picker.selectedDate.getMonth(), data.month)
            compare(picker.selectedDate.getDate(), data.day)
        }

        function test_buttonRow() {
            failOnWarning(/TypeError/)
            const row = createTemporaryObject(buttonRowComponent, root)
            // Right of the last button
            mouseClick(row, row.width - 5, row.height / 2)
            compare(row.currentIndex, -1)
            mouseClick(row, 5, row.height / 2)
            compare(row.currentIndex, 0)
        }

        // The blue marker is under the selected button, also with a start value and after changes from outside
        function test_buttonRowMarker_data() {
            return [
                {tag: "nothing", start: -1},
                {tag: "first", start: 0},
                {tag: "second", start: 1}
            ]
        }

        function checkMarker(row) {
            const selected = row.currentIndex >= 0
            tryCompare(findChild(row, "selecter"), "visible", selected)
            if (selected) {
                const button = findChild(row, "button" + row.currentIndex)
                verify(button.width > 0)
                tryCompare(findChild(row, "selecter"), "width", button.width)
                tryCompare(findChild(row, "selecter"), "x", button.x)
            }
        }

        function test_buttonRowMarker(data) {
            const row = createTemporaryObject(buttonRowComponent, root, {currentIndex: data.start})
            checkMarker(row)
            mouseClick(findChild(row, "button0"))
            compare(row.currentIndex, 0)
            checkMarker(row)
            for (const index of [1, 0, -1]) {
                row.currentIndex = index
                checkMarker(row)
            }
        }

        function test_emptyButtonRow() {
            failOnWarning(/TypeError/)
            const row = createTemporaryObject(emptyButtonRowComponent, root)
            mouseClick(row, 5, row.height / 2)
            compare(row.currentIndex, -1)
        }

        function test_actionButtonCorner() {
            const item = createTemporaryObject(actionButtonComponent, root)
            clickSpy.target = item.button
            clickSpy.clear()
            mouseClick(item.button, 5, 5)
            compare(clickSpy.count, 1)
            clickSpy.target = null
        }

        function test_disabledImage_data() {
            return [
                {tag: "Button", type: "Button { enabled: false }"},
                {tag: "ButtonRow", type: "ButtonRow { enabled: false }"}
            ]
        }

        function findOverlay(item) {
            if (String(item.source).indexOf("disabled-overlay") >= 0) {
                return item
            }
            for (let i = 0; i < item.children.length; i++) {
                const overlay = findOverlay(item.children[i])
                if (overlay) {
                    return overlay
                }
            }
            return null
        }

        function test_disabledImage(data) {
            const control = createTemporaryQmlObject("import Nemo.Controls\n" + data.type, root)
            const overlay = findOverlay(control)
            verify(!!overlay)
            compare(overlay.visible, true)
            tryCompare(overlay, "status", Image.Ready)
        }
    }
}
