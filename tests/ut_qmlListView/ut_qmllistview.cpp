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

#include "ut_qmllistview.h"
#include <QtTest/QtTest>
#include <qmltest.h>

#include <QQuickItem>

void Ut_QmlListView::checkWarning()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListView/test.qml");
    QCOMPARE(test->warnings(), 0);
}

void Ut_QmlListView::highlightStartsWithKeyboard()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListView/keyboard.qml");
    QQuickItem* list = test->rootObject();
    QVERIFY(list);
    QTRY_COMPARE(list->property("count").toInt(), 3);
    QCOMPARE(list->property("currentIndex").toInt(), -1);

    QVERIFY(QTest::qWaitForWindowActive(test));
    QTest::keyClick(test, Qt::Key_Down);
    QCOMPARE(list->property("currentIndex").toInt(), 0);
    QTest::keyClick(test, Qt::Key_Down);
    QCOMPARE(list->property("currentIndex").toInt(), 1);
    delete test;
}

QTEST_MAIN(Ut_QmlListView)
