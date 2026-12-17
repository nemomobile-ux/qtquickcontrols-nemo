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

    // Every visible pixel gets the color, for any color of the picture
    function test_color(data) {
        if (GraphicsInfo.api === GraphicsInfo.Software) {
            skip("The software renderer does not draw effects")
        }
        const icon = createTemporaryObject(iconComponent, this, {
            source: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40'>"
                    + "<rect width='20' height='40' fill='" + data.tag + "'/></svg>" })
        tryCompare(icon, "status", Image.Ready)
        waitForRendering(icon)
        const image = grabImage(icon)
        fuzzyCompare(image.pixel(10, 20), "#0091e5", 3)
        // Beside the picture: the white window
        fuzzyCompare(image.pixel(30, 20), "white", 3)
    }
}
