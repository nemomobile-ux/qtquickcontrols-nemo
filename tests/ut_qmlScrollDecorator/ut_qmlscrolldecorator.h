#ifndef UT_QMLACTIONBUTTON_H
#define UT_QMLACTIONBUTTON_H

#include <QObject>

class Ut_QmlScrollDecorator : public QObject {
    Q_OBJECT
private slots:
    void checkWarning();
    void border();
    void borderColorOfTheme();
    void siblingBelowTop();
};

#endif
