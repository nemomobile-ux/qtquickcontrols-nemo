import QtQuick
import Nemo
import Nemo.Controls

// ErrorStackPage is a page in the stack of an ApplicationWindow, so the test loads it as in an app
ApplicationWindow {
    initialPage: ErrorStackPage {
        error: "Test error"
    }
}
