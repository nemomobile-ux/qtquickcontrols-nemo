import QtQuick
import QtTest

import Nemo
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
        id: timePickerComponent
        TimePicker { readOnly: false }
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

    Component {
        id: listComponent
        ListView {
            width: 480
            height: 600
            model: ListModel {
                ListElement { name: "one" }
                ListElement { name: "two" }
                ListElement { name: "two" }
            }
            delegate: Item {
                width: 480
                height: 50
            }
        }
    }

    SignalSpy {
        id: clickSpy
        signalName: "clicked"
    }

    TestCase {
        name: "Controls"
        when: windowShown

        // Every week is one row below the names of the days, whatever the width is
        function test_datePickerHasSevenColumns() {
            const picker = createTemporaryObject(datePickerComponent, root)
            for (let width = 300; width < 1500; width += 7) {
                picker.width = width + width % 5 / 5
                verify(Math.floor(picker._daysGrid.width / picker._daysGrid.cellWidth) === 7, "width " + picker.width)
            }
        }

        // In landscape a page gives the picker less height than width
        function test_datePickerFitsHeight() {
            const picker = createTemporaryObject(datePickerComponent, root, {width: 900, height: 400})
            picker.selectedDate = new Date(2026, 10, 15)
            compare(picker._daysGrid.rows, 6)
            verify(picker._daysGrid.y + picker._daysGrid.height <= 400.5)
            picker.height = picker.implicitHeight
            compare(picker._daysGrid.cellHeight, picker._daysGrid.cellWidth)
        }

        // The circle is in the middle of a picker that is wider than high: a click at its right edge sets 15 minutes
        function test_timePickerInWideArea() {
            const picker = createTemporaryObject(timePickerComponent, root, {width: 470, height: 300})
            picker.currentTime = new Date(2026, 0, 1, 10, 0)
            mouseClick(picker, 235 + 150 - 3, 150)
            compare(picker.currentTime.getMinutes(), 15)
            mouseClick(picker, 3, 150)
            compare(picker.currentTime.getMinutes(), 15)
        }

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

        // A list has headings only when the application sets a section property
        function test_listSections() {
            const list = createTemporaryObject(listComponent, root)
            tryCompare(list, "contentHeight", 150)
            list.section.property = "name"
            tryVerify(function() { return list.contentHeight > 150 })
            verify(list.contentHeight <= 150 + 2 * Theme.itemHeightMedium)
        }
    }
}
