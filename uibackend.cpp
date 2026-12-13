#include "uibackend.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QSettings>

uiBackend::uiBackend(QObject *parent)
    : QObject{parent}
{}


void uiBackend::saveLayout(const QString &jsonConfig)
{
    QSettings settings("Verya", "RouteLedger/layout");
    const QJsonDocument incoming = QJsonDocument::fromJson(jsonConfig.toUtf8());
    if (incoming.isObject()) {
        settings.setValue("dynamic_layout", jsonConfig);
    }
}



QString uiBackend::loadLayout()
{
    QSettings settings("Verya", "RouteLedger/layout");
    //qDebug() << "loaded layout data: " << settings.value("dynamic_layout", "[]").toString();
    return settings.value("dynamic_layout", "{}").toString();
}
