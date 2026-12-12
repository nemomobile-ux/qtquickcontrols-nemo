/*
 * Copyright (C) 2026 Jozef Mlich <jmlich83@gmail.com>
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

#include "ut_themeprovider.h"

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QtTest/QtTest>

static QObject* importNemo(QQmlEngine* engine)
{
    engine->addImportPath(QString(BUILD_DIR));
    QQmlComponent component(engine);
    component.setData("import QtQuick\nimport Nemo\nQtObject { }\n", QUrl());
    return component.create();
}

// Without a "theme" provider the Nemo plugin adds its own
void Ut_ThemeProvider::addsProvider()
{
    QQmlEngine engine;
    QObject* object = importNemo(&engine);
    QVERIFY(object);
    QVERIFY(engine.imageProvider(QStringLiteral("theme")));
    delete object;
}

// A provider added before, such as kremnium's for Silica icon names, stays
void Ut_ThemeProvider::keepsExistingProvider()
{
    QQmlEngine engine;
    QQuickImageProvider* provider = new QQuickImageProvider(QQuickImageProvider::Image);
    engine.addImageProvider(QStringLiteral("theme"), provider);
    QObject* object = importNemo(&engine);
    QVERIFY(object);
    QVERIFY(engine.imageProvider(QStringLiteral("theme")) == provider);
    delete object;
}

QTEST_MAIN(Ut_ThemeProvider)
