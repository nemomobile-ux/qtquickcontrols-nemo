import QtQuick
import QtTest
import Nemo.Controls

TestCase {
    name: "NemoIconColor"
    when: windowShown
    visible: true
    width: 100
    height: 100

    Component {
        id: iconComponent
        NemoIcon { width: 40; height: 40; color: "#0091e5" }
    }

    function test_color_data() {
        return [{ tag: "black" }, { tag: "gray" }, { tag: "white" }, { tag: "red" }]
    }

    // Every visible pixel gets the color, for any color of the picture.
    // The software renderer (offscreen tests) has no shaders and takes another way
    function test_color(data) {
        const icon = createTemporaryObject(iconComponent, this, {
            source: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40'>"
                    + "<rect width='20' height='40' fill='" + data.tag + "'/></svg>" })
        tryCompare(icon, "status", Image.Ready)
        // Drawn when the left half is not the white window anymore
        tryVerify(function() { return !Qt.colorEqual(grabImage(icon).pixel(10, 20), "white") })
        const image = grabImage(icon)
        fuzzyCompare(image.pixel(10, 20), "#0091e5", 3)
        // Beside the picture: the white window
        fuzzyCompare(image.pixel(30, 20), "white", 3)
    }

    // Relative to this file, as in Image
    function test_relativeSource() {
        const icon = createTemporaryObject(iconComponent, this, { source: "nemoicon-left-half.svg" })
        tryCompare(icon, "status", Image.Ready)
        tryVerify(function() { return Qt.colorEqual(grabImage(icon).pixel(10, 20), "#0091e5") })
        fuzzyCompare(grabImage(icon).pixel(30, 20), "white", 3)
    }

    function test_colorChange() {
        const icon = createTemporaryObject(iconComponent, this, {
            source: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40'>"
                    + "<rect width='40' height='40' fill='black'/></svg>" })
        tryCompare(icon, "status", Image.Ready)
        icon.color = "#ff0000"
        tryVerify(function() { return Qt.colorEqual(grabImage(icon).pixel(20, 20), "#ff0000") })
    }
}
