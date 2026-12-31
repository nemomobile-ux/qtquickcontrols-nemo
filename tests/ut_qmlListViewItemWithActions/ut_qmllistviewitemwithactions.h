#ifndef UT_QMLACTIONBUTTON_H
#define UT_QMLACTIONBUTTON_H

#include <QObject>
#include <QTemporaryDir>

class Ut_QmlListViewItemWithActions : public QObject {
    Q_OBJECT
private slots:
    void initTestCase();
    void checkWarning();
    void hiddenActionsTakeNoClicks();
    void clickedActionHidesActions();
    void pressedOnLightTheme();
    void themeIconColorized();
    void fileIconColorized();
    void arrowColorized();
    void outsideTapHidesActions();

private:
    QTemporaryDir m_themeDir;
};

#endif
