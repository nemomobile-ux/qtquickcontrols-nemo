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

#include "ut_qmlscrolldecorator.h"
#include <QtGui/QColor>
#include <QtQml/QQmlEngine>
#include <QtQuick/QQuickItem>
#include <QtTest/QtTest>
#include <qmltest.h>

void Ut_QmlScrollDecorator::checkWarning()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlScrollDecorator/test.qml");
    QCOMPARE(test->warnings(), 0);
}

// A half transparent border of the background color keeps the bar visible over a selected item, which has the same
// color as the bar
void Ut_QmlScrollDecorator::border()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlScrollDecorator/test.qml");
    QObject* border = test->rootObject()->property("border").value<QObject*>();
    QVERIFY(border);
    QVERIFY(border->property("width").toReal() > 0);
    QCOMPARE(border->property("color").value<QColor>().alpha(), 128);
    delete test;
}

// Theme colors are strings: the border must still have the background color of a theme that is not black
void Ut_QmlScrollDecorator::borderColorOfTheme()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlScrollDecorator/test.qml");
    QObject* theme = test->engine()->singletonInstance<QObject*>("Nemo", "Theme");
    QVERIFY(theme);
    bool loaded = false;
    QMetaObject::invokeMethod(theme, "loadTheme", Q_RETURN_ARG(bool, loaded),
        Q_ARG(QString, QString(SOURCE_DIR) + "/tests/ut_coreTheme/testTheme.json"));
    QVERIFY(loaded);
    QCOMPARE(theme->property("backgroundColor").toString(), QString("#444444"));

    QObject* border = test->rootObject()->property("border").value<QObject*>();
    QColor color = border->property("color").value<QColor>();
    QCOMPARE(color.red(), 0x44);
    QCOMPARE(color.green(), 0x44);
    QCOMPARE(color.blue(), 0x44);
    QCOMPARE(color.alpha(), 128);
    delete test;
}

// A flickable below other items: the bar moves along the flickable, not along its parent
void Ut_QmlScrollDecorator::siblingBelowTop()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlScrollDecorator/offset.qml");
    QQuickItem* flickable = test->rootObject()->findChild<QQuickItem*>("flickable");
    QQuickItem* decorator = test->rootObject()->findChild<QQuickItem*>("decorator");
    QVERIFY(flickable);
    QVERIFY(decorator);
    QCOMPARE(decorator->y(), flickable->y());

    flickable->setProperty("contentY", 1200);
    QCOMPARE(decorator->y() + decorator->height(), flickable->y() + flickable->height());
    delete test;
}

QTEST_MAIN(Ut_QmlScrollDecorator)
