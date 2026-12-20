import QtQuick
import QtQuick.Controls
import Nemo
import Nemo.Controls

TextArea {
    // The theme font and color, not the ones of the default Qt Quick Controls style
    readonly property bool themed: font.pixelSize === Theme.fontSizeMedium && font.family === Theme.fontFamily
        && Qt.colorEqual(color, Theme.textColor)
}
