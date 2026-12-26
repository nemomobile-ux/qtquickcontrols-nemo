/*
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

#include "ut_installedmodule.h"

#include <QFile>
#include <QProcess>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QtTest/QtTest>

// The other tests load the modules of the build tree. This test installs the project into a folder and loads the
// modules from there.
void Ut_InstalledModule::initTestCase()
{
    QProcess install;
    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert("DESTDIR", INSTALL_ROOT);
    install.setProcessEnvironment(environment);
    install.setProcessChannelMode(QProcess::MergedChannels);
    install.start(CMAKE_COMMAND, { "--install", BUILD_DIR });
    QVERIFY(install.waitForFinished(60000));
    QVERIFY2(install.exitCode() == 0, install.readAll().constData());
}

// Every type of the module in the build tree is a type of the installed module too
void Ut_InstalledModule::types_data()
{
    QTest::addColumn<QString>("module");
    QTest::addColumn<QString>("type");

    const QStringList modules = { "Nemo.Controls", "Nemo.Dialogs" };
    for (const QString& module : modules) {
        QFile qmldir(QString(BUILD_DIR) + "/" + QString(module).replace('.', '/') + "/qmldir");
        QVERIFY2(qmldir.open(QIODevice::ReadOnly), qPrintable(qmldir.fileName()));
        while (!qmldir.atEnd()) {
            // A type line: "Button 2.0 qml/Button.qml"
            const QStringList fields = QString(qmldir.readLine()).split(' ', Qt::SkipEmptyParts);
            if (fields.size() == 3 && fields[0].at(0).isUpper() && fields[2].trimmed().endsWith(".qml")) {
                QTest::newRow(qPrintable(module + " " + fields[0])) << module << fields[0];
            }
        }
    }
}

void Ut_InstalledModule::types()
{
    QFETCH(QString, module);
    QFETCH(QString, type);

    QQmlEngine engine;
    engine.addImportPath(INSTALLED_QML_DIR);
    QQmlComponent component(&engine);
    component.loadFromModule(module, type);
    QVERIFY2(component.isReady(), qPrintable(component.errorString()));
    // Loaded from the plugin's resources, where qmlcachegen compiled it
    const QString modulePath = "/" + QString(module).replace('.', '/') + "/";
    QCOMPARE(component.url().toString(), "qrc:" + modulePath + type + ".qml");
    // The plain file stays at its old path
    QVERIFY(QFile::exists(INSTALLED_QML_DIR + modulePath + type + ".qml"));
}

// Apps import the modules with these versions
void Ut_InstalledModule::versions()
{
    QQmlEngine engine;
    engine.addImportPath(INSTALLED_QML_DIR);
    QQmlComponent component(&engine);
    component.setData("import QtQuick\n"
                      "import Nemo.Controls 2.0\n"
                      "import Nemo.Dialogs 1.0\n"
                      "Item {\n"
                      "    property Item button: Button {}\n"
                      "    property Item dialog: QueryDialog {}\n"
                      "}\n",
        QUrl::fromLocalFile(QString(INSTALL_ROOT) + "/versions.qml"));
    std::unique_ptr<QObject> item(component.create());
    QVERIFY2(item, qPrintable(component.errorString()));
}

// ApplicationWindow finds ErrorStackPage next to it when a page fails to load
void Ut_InstalledModule::brokenPage()
{
    QQmlEngine engine;
    engine.addImportPath(INSTALLED_QML_DIR);
    QQmlComponent component(&engine);
    component.setData("import QtQuick\n"
                      "import Nemo.Controls\n"
                      "ApplicationWindow {\n"
                      "    property Item page: pageStack.push(Qt.resolvedUrl(\"MissingPage.qml\"))\n"
                      "}\n",
        QUrl::fromLocalFile(QString(INSTALL_ROOT) + "/test.qml"));
    QTest::ignoreMessage(QtWarningMsg, QRegularExpression("Cannot load page .*MissingPage.qml"));
    std::unique_ptr<QObject> window(component.create());
    QVERIFY2(window, qPrintable(component.errorString()));
    QQuickItem* page = window->property("page").value<QQuickItem*>();
    QVERIFY(page);
    const QString error = page->property("error").toString();
    QVERIFY2(error.contains("MissingPage.qml"), qPrintable(error));
}

// The Theme singleton with every version of the import that apps use
void Ut_InstalledModule::themeImports_data()
{
    QTest::addColumn<QString>("import");
    QTest::newRow("no version") << "import Nemo";
    QTest::newRow("1.0") << "import Nemo 1.0";
    QTest::newRow("2.0") << "import Nemo 2.0";
}

void Ut_InstalledModule::themeImports()
{
    QFETCH(QString, import);

    QQmlEngine engine;
    engine.addImportPath(INSTALLED_QML_DIR);
    QQmlComponent component(&engine);
    component.setData(("import QtQuick\n" + import + "\nQtObject { property real size: Theme.itemHeightSmall }\n").toUtf8(),
        QUrl::fromLocalFile(QString(INSTALL_ROOT) + "/theme.qml"));
    std::unique_ptr<QObject> object(component.create());
    QVERIFY2(object, qPrintable(component.errorString()));
    QVERIFY(object->property("size").toReal() > 0);
}

// qmlcachegen compiles the bindings that use Theme into C++ only when the type information describes it
void Ut_InstalledModule::themeTypeInfo()
{
    QFile qmltypes(QString(BUILD_DIR) + "/Nemo/nemocoreplugin.qmltypes");
    QVERIFY2(qmltypes.open(QIODevice::ReadOnly), qPrintable(qmltypes.fileName()));
    const QString text = qmltypes.readAll();
    QVERIFY2(text.contains("\"Nemo/Theme 1.0\""), qPrintable(text));
    QVERIFY(text.contains("isSingleton: true"));
}

QTEST_MAIN(Ut_InstalledModule)
