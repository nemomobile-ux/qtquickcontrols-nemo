/*
 * Copyright (C) 2025 Chupligin Sergey <neochapay@gmail.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Library General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Library General Public License for more details.
 *
 * You should have received a copy of the GNU Library General Public License
 * along with this library; see the file COPYING.LIB.  If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 */

#include "ut_qmllistviewitemwithactions.h"
#include <QQmlEngine>
#include <QQuickItem>
#include <QtTest/QtTest>
#include <qmltest.h>

// The theme image provider reads the theme from M_THEME_DIR: a glacier theme with one black icon
void Ut_QmlListViewItemWithActions::initTestCase()
{
    QVERIFY(m_themeDir.isValid());
    const QString themePath = m_themeDir.path() + "/glacier";
    const QString iconsPath = themePath + "/fontawesome/icons";
    QVERIFY(QDir().mkpath(iconsPath));
    QFile index(themePath + "/index.theme");
    QVERIFY(index.open(QIODevice::WriteOnly));
    index.write("[X-MeeGoTouch-Metatheme]\nName=glacier\n");
    index.close();
    QImage icon(64, 64, QImage::Format_ARGB32);
    icon.fill(Qt::black);
    QVERIFY(icon.save(iconsPath + "/black.png"));
    qputenv("M_THEME_DIR", m_themeDir.path().toUtf8());
}

void Ut_QmlListViewItemWithActions::checkWarning()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/test.qml");
    QCOMPARE(test->warnings(), 0);
}

void Ut_QmlListViewItemWithActions::hiddenActionsTakeNoClicks()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/actions.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* root = test->rootObject();

    // The hidden action lies left of the item, at x 100-200 of the window.
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(150, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 0);

    // Press and hold shows the actions inside the item; the action is then at x 200-300.
    QTest::mousePress(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(1200);
    QTest::mouseRelease(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(400);
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(250, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 1);
    delete test;
}

// A clicked action hides the actions, so they do not stay open under the page that the action opens
void Ut_QmlListViewItemWithActions::clickedActionHidesActions()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/actions.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* root = test->rootObject();

    QTest::mousePress(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(1200);
    QTest::mouseRelease(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(400);
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(250, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 1);

    // Hidden again: the place of the action shows the item
    QTest::qWait(400);
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(250, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 1);
    delete test;
}

// A pressed item darkens the white background of the light orange theme
void Ut_QmlListViewItemWithActions::pressedOnLightTheme()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/pressed.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* theme = test->engine()->singletonInstance<QObject*>("Nemo", "Theme");
    QVERIFY(theme);
    bool loaded = false;
    QMetaObject::invokeMethod(theme, "loadTheme", Q_RETURN_ARG(bool, loaded),
        Q_ARG(QString, QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json"));
    QVERIFY(loaded);
    QTest::qWait(200);

    const QPoint point(200, 50);
    const QColor released = test->grabWindow().pixelColor(point);
    QCOMPARE(released, QColor(Qt::white));
    QTest::mousePress(test, Qt::LeftButton, Qt::NoModifier, point);
    QTest::qWait(100);
    const QColor pressed = test->grabWindow().pixelColor(point);
    QTest::mouseRelease(test, Qt::LeftButton, Qt::NoModifier, point);
    QVERIFY2(pressed.lightness() < released.lightness(), qPrintable(pressed.name()));
    delete test;
}

// The color in the middle of the icon of the list item named itemName
static QColor iconColor(QmlTest* test, const QString& itemName)
{
    QQuickItem* item = test->rootObject()->findChild<QQuickItem*>(itemName);
    if (!item) {
        return QColor();
    }
    const QList<QQuickItem*> children = item->findChildren<QQuickItem*>();
    for (QQuickItem* child : children) {
        if (QString(child->metaObject()->className()) == "QQuickLoader") {
            const QPointF center = child->mapToScene(QPointF(child->width() / 2, child->height() / 2));
            return test->grabWindow().pixelColor(center.toPoint());
        }
    }
    return QColor();
}

void Ut_QmlListViewItemWithActions::themeIconColorized()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/icon.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QTest::qWait(200);
    const QColor textColor = test->rootObject()->property("textColor").value<QColor>();
    QCOMPARE(iconColor(test, "colorized"), textColor);
    QCOMPARE(iconColor(test, "notColorized"), QColor(Qt::black));
    delete test;
}

// An icon file is painted in the text color too: a white icon shows on the white background of a light theme
void Ut_QmlListViewItemWithActions::fileIconColorized()
{
    QImage icon(64, 64, QImage::Format_ARGB32);
    icon.fill(Qt::white);
    const QString iconPath = m_themeDir.path() + "/white.png";
    QVERIFY(icon.save(iconPath));

    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/fileicon.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* theme = test->engine()->singletonInstance<QObject*>("Nemo", "Theme");
    QVERIFY(theme);
    bool loaded = false;
    QMetaObject::invokeMethod(theme, "loadTheme", Q_RETURN_ARG(bool, loaded),
        Q_ARG(QString, QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json"));
    QVERIFY(loaded);
    QCOMPARE(theme->property("textColor").value<QColor>(), QColor(Qt::black));

    test->rootObject()->setProperty("fileIcon", QUrl::fromLocalFile(iconPath).toString());
    QTest::qWait(500);
    QCOMPARE(iconColor(test, "colorized"), QColor(Qt::black));
    QCOMPARE(iconColor(test, "notColorized"), QColor(Qt::white));
    delete test;
}

// The white arrow file is painted in the text color: black in the light orange theme
void Ut_QmlListViewItemWithActions::arrowColorized()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/arrow.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* theme = test->engine()->singletonInstance<QObject*>("Nemo", "Theme");
    QVERIFY(theme);
    bool loaded = false;
    QMetaObject::invokeMethod(theme, "loadTheme", Q_RETURN_ARG(bool, loaded),
        Q_ARG(QString, QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json"));
    QVERIFY(loaded);
    QTest::qWait(500);

    QQuickItem* arrow = nullptr;
    const QList<QQuickItem*> children = test->rootObject()->findChildren<QQuickItem*>();
    for (QQuickItem* child : children) {
        if (child->property("source").toString().contains("listview-icon-arrow.svg")) {
            arrow = child;
        }
    }
    QVERIFY(arrow);
    const QPointF center = arrow->mapToScene(QPointF(arrow->width() / 2, arrow->height() / 2));
    QCOMPARE(test->grabWindow().pixelColor(center.toPoint()), QColor(Qt::black));
    delete test;
}

// A tap outside the item hides its actions
void Ut_QmlListViewItemWithActions::outsideTapHidesActions()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/actions.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* root = test->rootObject();

    QTest::mousePress(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(1200);
    QTest::mouseRelease(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(400);

    // Empty space left of the item
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(50, 50));
    QTest::qWait(400);

    // Hidden again: the place of the action shows the item
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(250, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 0);
    delete test;
}

QTEST_MAIN(Ut_QmlListViewItemWithActions)
