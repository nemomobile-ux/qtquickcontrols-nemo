#include <MDConfItem>
#include <QtQuickTest>

// The window animation setting that dconf returns: on, unless the test sets NEMO_TEST_WINDOW_ANIMATION=0. This
// definition replaces the one of libmlite, also for the Nemo plugin. The other keys have their default.
QVariant MDConfItem::value(const QVariant& def) const
{
    if (key() == "/home/glacier/homeScreen/windowAnimation") {
        return QVariant(qEnvironmentVariable("NEMO_TEST_WINDOW_ANIMATION", "1") != "0");
    }
    return def;
}

QUICK_TEST_MAIN(qmldialogs)
