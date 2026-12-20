#pragma once

#include <QObject>
#include <QSqlDatabase>
#include <QVariant>
#include <QJsonObject>
#include <QUrl>

class LedgerStore final : public QObject
{
    Q_OBJECT
public:
    ~LedgerStore() override;
    void initialize();
    void saveLayout(const QString &json);
    void search(const QString &term);
    void savePlace(const QVariantMap &place);
    void removePlace(qint64 id);
    void searchActivities(const QString &term);
    void saveActivity(const QVariantMap &activity);
    void removeActivity(qint64 id);
    void loadTrips();
    void changeTrip(const QString &action, const QVariantMap &data);
    void transfer(const QUrl &url, const QString &scope, bool importing);
    void resolveImport(const QVariantList &answers);

signals:
    void initialized(QString layout, bool ready);
    void layoutFailed();
    void results(QVariantList rows, bool success);
    void changed(QString error);
    void activitiesLoaded(QVariantList rows, bool success);
    void activityChanged(QString error);
    void tripsLoaded(QVariantList rows, bool success);
    void tripChanged(QString error);
    void duplicatesFound(QVariantList conflicts);
    void transferDone(QString error, QString layout);

private:
    bool open();
    bool migrate(const QString &resource);
    QSqlDatabase database;
    QJsonObject pendingTables;
    QString pendingScope;
    QStringList pendingKeys;
};
