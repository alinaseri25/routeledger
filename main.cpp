#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQmlContext>

#include <version.h>
#include <uibackend.h>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("Verya"));
    app.setApplicationName(QStringLiteral("RouteLedger"));
    app.setApplicationVersion(VERSION_STRING);
    app.setWindowIcon(QIcon(QStringLiteral(":/assets/icon-256.png")));

    QQmlApplicationEngine engine;

    uiBackend *myBackend = new uiBackend(&app);
    engine.setInitialProperties({{"backend", QVariant::fromValue(myBackend)}});

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("RouteLedger", "Main");

    return QGuiApplication::exec();
}
