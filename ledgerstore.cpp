#include "ledgerstore.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QSettings>
#include <QSqlQuery>
#include <QSqlError>
#include <QStandardPaths>
#include <QUuid>
#include <cmath>

LedgerStore::~LedgerStore()
{
    const auto connection = database.connectionName();
    database = {};
    if (!connection.isEmpty())
        QSqlDatabase::removeDatabase(connection);
}

bool LedgerStore::open()
{
    const auto path = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    if (path.isEmpty() || !QDir().mkpath(path))
        return false;
    database = QSqlDatabase::addDatabase("QSQLITE", QUuid::createUuid().toString());
    database.setDatabaseName(QDir(path).filePath("RouteLedger.sqlite"));
    database.setConnectOptions("QSQLITE_BUSY_TIMEOUT=3000");
    if (!database.open())
        return false;
    QSqlQuery query(database);
    if (!query.exec("PRAGMA foreign_keys = ON") || !query.exec("PRAGMA foreign_keys")
        || !query.next() || !query.value(0).toBool()
        || !query.exec("PRAGMA user_version") || !query.next())
        return false;
    const int version = query.value(0).toInt();
    query.finish();
    if (version == 3)
        return true;
    if (version < 0 || version > 3 || !database.transaction())
        return false;
    if (version == 0) {
        if (!migrate(":/migrations/001_initial.sql")) {
            database.rollback();
            return false;
        }
        QSettings legacy("Verya", "RouteLedger/layout");
        auto layout = legacy.value("dynamic_layout").toString();
        if (!QJsonDocument::fromJson(layout.toUtf8()).isObject())
            layout = "{}";
        query.prepare("INSERT INTO ui_settings(id, layout) VALUES(1, ?)");
        query.addBindValue(layout);
        if (!query.exec()) {
            database.rollback();
            return false;
        }
    }
    if ((version < 2 && !migrate(":/migrations/002_travel_activities.sql"))
        || !migrate(":/migrations/003_trips.sql") || !database.commit()) {
        database.rollback();
        return false;
    }
    return true;
}

bool LedgerStore::migrate(const QString &resource)
{
    QFile migration(resource);
    if (!migration.open(QIODevice::ReadOnly))
        return false;
    QSqlQuery query(database);
    const auto statements = QString::fromUtf8(migration.readAll()).split(';');
    for (const auto &statement : statements) {
        if (!statement.trimmed().isEmpty() && !query.exec(statement))
            return false;
    }
    return true;
}

void LedgerStore::searchActivities(const QString &term)
{
    QSqlQuery query(database);
    query.prepare("SELECT id,name,description FROM travel_activities WHERE deleted=0 "
                  "AND (instr(lower(name),lower(?)) OR instr(lower(description),lower(?))) "
                  "ORDER BY name COLLATE NOCASE,id");
    const QString filter = term.isEmpty() ? QStringLiteral("") : term.trimmed();
    query.addBindValue(filter);
    query.addBindValue(filter);
    if (!query.exec()) {
        emit activitiesLoaded({}, false);
        return;
    }
    QVariantList rows;
    while (query.next()) {
        rows.append(QVariantMap{{"id", query.value(0).toString()},
                                {"name", query.value(1)}, {"description", query.value(2)}});
    }
    emit activitiesLoaded(rows, !query.lastError().isValid());
}

void LedgerStore::saveActivity(const QVariantMap &activity)
{
    const auto name = activity.value("name").toString().trimmed();
    if (name.isEmpty()) {
        emit activityChanged(tr("Enter an activity name."));
        return;
    }
    const auto description = activity.value("description").toString().trimmed();
    const auto id = activity.value("id").toString();
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    QSqlQuery query(database);
    if (id.isEmpty())
        query.prepare("INSERT INTO travel_activities(name,description,updated_at,created_at) VALUES(?,?,?,?)");
    else
        query.prepare("UPDATE travel_activities SET name=?,description=?,updated_at=? WHERE id=? AND deleted=0");
    query.addBindValue(name);
    query.addBindValue(description.isNull() ? QStringLiteral("") : description);
    query.addBindValue(now);
    query.addBindValue(id.isEmpty() ? now : id.toLongLong());
    emit activityChanged(query.exec() && query.numRowsAffected() == 1
                         ? QString() : tr("Could not save the activity."));
}

void LedgerStore::removeActivity(qint64 id)
{
    QSqlQuery query(database);
    query.prepare("UPDATE travel_activities SET deleted=1,updated_at=? WHERE id=? AND deleted=0");
    query.addBindValue(QDateTime::currentSecsSinceEpoch());
    query.addBindValue(id);
    emit activityChanged(query.exec() && query.numRowsAffected() == 1
                         ? QString() : tr("Could not remove the activity."));
}

void LedgerStore::initialize()
{
    if (open()) {
        QSqlQuery query(database);
        if (query.exec("SELECT layout FROM ui_settings WHERE id=1") && query.next()) {
            emit initialized(query.value(0).toString(), true);
            return;
        }
    }
    database.close();
    emit initialized("{}", false);
}

void LedgerStore::saveLayout(const QString &json)
{
    QSqlQuery query(database);
    query.prepare("UPDATE ui_settings SET layout=? WHERE id=1");
    query.addBindValue(json);
    if (!database.isOpen() || !QJsonDocument::fromJson(json.toUtf8()).isObject()
        || !query.exec() || query.numRowsAffected() != 1)
        emit layoutFailed();
}

void LedgerStore::search(const QString &term)
{
    QVariantList rows;
    QSqlQuery query(database);
    query.prepare("SELECT id,name,address,description,latitude,longitude FROM places "
                  "WHERE deleted=0 AND (instr(lower(name),lower(?)) OR instr(lower(address),lower(?))) "
                  "ORDER BY name COLLATE NOCASE,id");
    const QString filter = term.isEmpty() ? QStringLiteral("") : term.trimmed();
    query.addBindValue(filter);
    query.addBindValue(filter);
    if (!database.isOpen() || !query.exec()) {
        emit results({}, false);
        return;
    }
    while (query.next()) {
        rows.append(QVariantMap{{"id", query.value(0).toString()}, {"name", query.value(1)},
            {"address", query.value(2)}, {"description", query.value(3)},
            {"latitude", query.isNull(4) ? QStringLiteral("") : QString::number(query.value(4).toDouble(), 'g', 16)},
            {"longitude", query.isNull(5) ? QStringLiteral("") : QString::number(query.value(5).toDouble(), 'g', 16)}});
    }
    emit results(rows, !query.lastError().isValid());
}

void LedgerStore::savePlace(const QVariantMap &place)
{
    const auto name = place.value("name").toString().trimmed();
    if (name.isEmpty()) {
        emit changed(tr("Enter a place name."));
        return;
    }
    const auto lat = place.value("latitude").toString().trimmed();
    const auto lon = place.value("longitude").toString().trimmed();
    QVariant latitude, longitude;
    if (!lat.isEmpty() || !lon.isEmpty()) {
        bool latOk, lonOk;
        const double north = lat.toDouble(&latOk);
        const double east = lon.toDouble(&lonOk);
        if (!latOk || !lonOk || !std::isfinite(north) || !std::isfinite(east)
            || std::abs(north) > 90 || std::abs(east) > 180) {
            emit changed(tr("Enter latitude from -90 to 90 and longitude from -180 to 180, or leave both blank."));
            return;
        }
        latitude = north;
        longitude = east;
    }
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    const auto id = place.value("id").toString();
    QSqlQuery query(database);
    if (id.isEmpty())
        query.prepare("INSERT INTO places(name,address,description,latitude,longitude,updated_at,created_at) VALUES(?,?,?,?,?,?,?)");
    else
        query.prepare("UPDATE places SET name=?,address=?,description=?,latitude=?,longitude=?,updated_at=? WHERE id=? AND deleted=0");
    query.addBindValue(name);
    for (const auto &field : {"address", "description"}) {
        const auto value = place.value(field).toString().trimmed();
        query.addBindValue(value.isNull() ? QStringLiteral("") : value);
    }
    query.addBindValue(latitude);
    query.addBindValue(longitude);
    query.addBindValue(now);
    query.addBindValue(id.isEmpty() ? now : id.toLongLong());
    emit changed(query.exec() && query.numRowsAffected() == 1 ? QString() : tr("Could not save the place."));
}

void LedgerStore::removePlace(qint64 id)
{
    QSqlQuery query(database);
    query.prepare("UPDATE places SET deleted=1,updated_at=? WHERE id=? AND deleted=0");
    query.addBindValue(QDateTime::currentSecsSinceEpoch());
    query.addBindValue(id);
    emit changed(query.exec() && query.numRowsAffected() == 1 ? QString() : tr("Could not remove the place."));
}
