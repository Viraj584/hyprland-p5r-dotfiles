#include "LayerShell.h"
#include "Bridge.h"

#include <QFileInfo>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char *argv[]) {
    qputenv("QT_QPA_PLATFORM", "wayland");
    qputenv("QSG_RENDER_LOOP", "threaded");

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("p5r-phantom-shell"));
    app.setQuitOnLastWindowClosed(false);

    qmlRegisterType<LayerWindow>("P5R", 1, 0, "LayerWindow");

    P5RBridge bridge;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("P5R"), &bridge);

    const QString appDir = QFileInfo(QCoreApplication::applicationFilePath()).absolutePath();
    engine.addImportPath(appDir);

    const QUrl mainQml = QUrl::fromLocalFile(appDir + QStringLiteral("/shell.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.load(mainQml);

    return app.exec();
}
