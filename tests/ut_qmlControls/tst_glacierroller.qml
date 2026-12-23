import QtQuick
import QtTest

import Nemo.Controls

// glacier-settings sets the index of a closed roller while its items are created (Display > Theme)
TestCase {
    id: testCase
    name: "GlacierRoller"
    when: windowShown
    width: 400
    height: 400

    ListModel {
        id: themes
        ListElement { name: "nemo" }
        ListElement { name: "orange" }
        ListElement { name: "purple" }
    }

    Component {
        id: rollerComponent
        GlacierRoller {
            id: roller
            width: 400
            model: themes
            delegate: GlacierRollerItem {
                property string name: model.name
                Text {
                    height: roller.itemHeight
                    text: name
                }
                Component.onCompleted: {
                    if (name === "purple") {
                        roller.currentIndex = index
                    }
                }
            }
        }
    }

    // glacier-browser fills the model when the roller is complete, then sets the index (Settings > Browser view)
    Component {
        id: appendedComponent
        GlacierRoller {
            id: appendedRoller
            property int startIndex: 0
            width: 400
            model: ListModel {
                id: modes
            }
            delegate: GlacierRollerItem {
                property string name: model.name
                Text {
                    height: appendedRoller.itemHeight
                    text: name
                }
            }
            Component.onCompleted: {
                modes.append({ "name": "auto" })
                modes.append({ "name": "mobile" })
                modes.append({ "name": "desktop" })
                currentIndex = startIndex
            }
        }
    }

    function findView(item) {
        for (var i = 0; i < item.children.length; i++) {
            if (item.children[i].pathItemCount !== undefined) {
                return item.children[i]
            }
        }
        return null
    }

    // The delegate whose middle is inside the closed roller: the one the user sees
    function shownName(view) {
        for (var i = 0; i < view.children.length; i++) {
            var item = view.children[i]
            if (item.name === undefined) {
                continue
            }
            var middle = item.mapToItem(view, 0, item.height / 2).y
            if (middle > 0 && middle < view.height) {
                return item.name
            }
        }
        return ""
    }

    function test_closedRollerShowsCurrentItem() {
        var roller = createTemporaryObject(rollerComponent, testCase)
        var view = findView(roller)
        verify(view !== null)
        compare(roller.currentIndex, 2)
        tryVerify(function() { return shownName(view) === "purple" }, 2000,
                  "The closed roller shows " + shownName(view) + ", not the current item")
    }

    function test_closedRollerShowsIndexSetAfterItems_data() {
        return [{ tag: "first", index: 0, name: "auto" }, { tag: "second", index: 1, name: "mobile" },
                { tag: "last", index: 2, name: "desktop" }]
    }

    function test_closedRollerShowsIndexSetAfterItems(data) {
        const roller = createTemporaryObject(appendedComponent, testCase, { startIndex: data.index })
        const view = findView(roller)
        verify(view !== null)
        compare(roller.currentIndex, data.index)
        tryVerify(function() { return shownName(view) === data.name }, 2000,
                  "The closed roller shows " + shownName(view) + ", not " + data.name)
        // An open roller starts from the item of the closed one
        compare(view.currentIndex, data.index)
    }

    // A roller opened and closed again shows an index set later by the app too
    function test_closedRollerShowsIndexSetAfterClosing() {
        const roller = createTemporaryObject(appendedComponent, testCase)
        const view = findView(roller)
        roller.activated = true
        tryCompare(view, "height", roller.itemHeight * roller.activateSize)
        roller.activated = false
        tryCompare(view, "height", roller.itemHeight)
        roller.currentIndex = 2
        tryVerify(function() { return shownName(view) === "desktop" }, 2000,
                  "The closed roller shows " + shownName(view) + ", not desktop")
    }
}
