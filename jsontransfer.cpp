#include "ledgerstore.h"

#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QSaveFile>
#include <QSet>
#include <QSqlError>
#include <QSqlQuery>
#include <QSqlRecord>

namespace {
const QStringList tables{"places", "travel_activities", "trips", "trip_stops", "ui_settings"};

QStringList included(const QString &scope)
{
    if (scope == "all")
        return tables;
    if (scope == "trips" || scope == "trip_stops")
        return tables.mid(0, scope == "trips" ? 3 : 4);
    return tables.contains(scope) ? QStringList{scope} : QStringList{};
}

QString normalized(const QString &text)
{
    return text.simplified().normalized(QString::NormalizationForm_C).toCaseFolded();
}

bool snapshot(QSqlDatabase db, const QString &scope, QJsonObject &output)
{
    const auto names = included(scope);
    for (const auto &table : names) {
        QString sql = "SELECT * FROM " + table;
        if (scope == "trips") {
            if (table == "places")
                sql += " WHERE id IN (SELECT origin_id FROM trips UNION SELECT destination_id FROM trips)";
            if (table == "travel_activities")
                sql += " WHERE id IN (SELECT activity_id FROM trips)";
        } else if (scope == "trip_stops") {
            if (table == "places")
                sql += " WHERE id IN (SELECT origin_id FROM trips JOIN trip_stops ON trips.id=trip_id "
                       "UNION SELECT destination_id FROM trips JOIN trip_stops ON trips.id=trip_id UNION SELECT place_id FROM trip_stops)";
            if (table == "travel_activities")
                sql += " WHERE id IN (SELECT trips.activity_id FROM trips JOIN trip_stops ON trips.id=trip_id "
                       "UNION SELECT activity_id FROM trip_stops)";
            if (table == "trips")
                sql += " WHERE id IN (SELECT trip_id FROM trip_stops)";
        }
        QSqlQuery query(db);
        if (!query.exec(sql + " ORDER BY id"))
            return false;
        const auto fields = query.record();
        QJsonArray rows;
        while (query.next()) {
            QJsonObject row;
            for (int index = 0; index < fields.count(); ++index) {
                row.insert(fields.fieldName(index), query.isNull(index) ? QJsonValue(QJsonValue::Null)
                                                                        : QJsonValue::fromVariant(query.value(index)));
            }
            rows.append(row);
        }
        if (query.lastError().isValid())
            return false;
        output.insert(table,rows);
    }
    return !names.isEmpty();
}

bool writeJson(const QString &path, const QByteArray &bytes)
{
    if (path.startsWith("content:")) {
        QFile file(path);
        return file.open(QIODevice::WriteOnly | QIODevice::Truncate)
               && file.write(bytes) == bytes.size() && file.flush();
    }
    QSaveFile file(path);
    return file.open(QIODevice::WriteOnly) && file.write(bytes) == bytes.size() && file.commit();
}

bool validRow(const QJsonObject &row, const QSqlRecord &fields)
{
    if (row.size() != fields.count() || row.value("id").toInteger() <= 0)
        return false;
    for (int index = 0; index < fields.count(); ++index) {
        const auto field = fields.fieldName(index);
        const auto value = row.value(field);
        if (value.isUndefined())
            return false;
        if (field == "name" || field == "description" || field == "address" || field == "layout") {
            if (!value.isString() || (field == "name" && value.toString().trimmed().isEmpty()))
                return false;
        } else if (field == "latitude" || field == "longitude") {
            if (!value.isNull() && !value.isDouble())
                return false;
        } else if (!(field == "ended_at" && value.isNull())) {
            if (!value.isDouble() || QJsonValue(value.toInteger()) != value)
                return false;
        }
    }
    return true;
}

QString rowKey(const QString &table, const QJsonObject &row)
{
    return table + ":" + QString::number(row.value("id").toInteger());
}

bool inspect(QSqlDatabase db, const QString &scope, const QJsonObject &data,
             QStringList &keys, QVariantList &conflicts)
{
    const auto names = included(scope);
    if (names.isEmpty() || data.size() != names.size())
        return false;
    for (const auto &table : names) {
        if (!data.value(table).isArray())
            return false;
        const auto rows = data.value(table).toArray();
        const auto fields = db.record(table);
        QSet<qint64> ids;
        QSet<QString> seen;
        if (table == "places" || table == "travel_activities") {
            QSqlQuery query(db);
            if (!query.exec("SELECT name FROM " + table))
                return false;
            while (query.next())
                seen.insert(normalized(query.value(0).toString()));
        }
        if (table == "ui_settings" && rows.size() != 1)
            return false;
        for (const auto &value : rows) {
            const auto row = value.toObject();
            const auto id = row.value("id").toInteger();
            if (!validRow(row,fields) || ids.contains(id))
                return false;
            ids.insert(id);
            if (table == "ui_settings" && (id != 1 ||
                !QJsonDocument::fromJson(row.value("layout").toString().toUtf8()).isObject()))
                return false;
            if (table != "places" && table != "travel_activities")
                continue;
            const auto name = row.value("name").toString();
            const auto key = normalized(name);
            if (seen.contains(key)) {
                keys.append(rowKey(table,row));
                conflicts.append(QVariantMap{{"table",table},{"name",name},
                    {"detail",row.value(table == "places" ? "address" : "description").toString()}});
            }
            seen.insert(key);
        }
    }
    return true;
}
}

void LedgerStore::transfer(const QUrl &url, const QString &scope, bool importing)
{
    const QString path = url.isLocalFile() ? url.toLocalFile()
                         : url.scheme() == "content" ? url.toString() : QString();
    if (path.isEmpty() || included(scope).isEmpty() || !pendingScope.isEmpty() || !database.isOpen()) {
        emit transferDone(tr("Select a valid file and table."), {});
        return;
    }
    if (!importing) {
        QJsonObject data;
        if ((url.isLocalFile() && QFileInfo(path) == QFileInfo(database.databaseName()))
            || !database.transaction()) {
            emit transferDone(tr("Cannot start export to this file."), {});
            return;
        }
        if (!snapshot(database,scope,data) || !database.commit()) {
            database.rollback();
            emit transferDone(tr("Could not read a consistent database snapshot."), {});
            return;
        }
        const QJsonObject document{{"format","RouteLedger"},{"version",1},{"schema",3},
                                   {"scope",scope},{"tables",data}};
        const bool written = writeJson(path,QJsonDocument(document).toJson());
        emit transferDone(written ? QString() : tr("Could not write the JSON file."), {});
        return;
    }
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        emit transferDone(tr("Could not open the selected file."), {});
        return;
    }
    const auto document = QJsonDocument::fromJson(file.readAll()).object();
    const auto data = document.value("tables").toObject();
    QVariantList conflicts;
    pendingKeys.clear();
    if (file.error() != QFileDevice::NoError || document.value("format") != "RouteLedger"
        || document.value("version").toInteger() != 1 || document.value("schema").toInteger() != 3
        || document.value("scope").toString() != scope
        || !inspect(database,scope,data,pendingKeys,conflicts)) {
        emit transferDone(tr("Invalid or incompatible file. Select an export for this scope."), {});
        return;
    }
    pendingTables = data;
    pendingScope = scope;
    if (conflicts.isEmpty())
        resolveImport({});
    else
        emit duplicatesFound(conflicts);
}

namespace {
using IdMap = QHash<QString, QHash<qint64,qint64>>;

bool merge(QSqlDatabase db, const QString &scope, const QJsonObject &data,
           const QSet<QString> &reuse, QString &layout)
{
    IdMap mapped;
    for (const auto &table : included(scope)) {
        const auto rows = data.value(table).toArray();
        if (table == "ui_settings") {
            const auto incoming = QJsonDocument::fromJson(rows.first().toObject().value("layout").toString().toUtf8()).object();
            QSqlQuery settings(db);
            if (!settings.exec("SELECT layout FROM ui_settings WHERE id=1") || !settings.next())
                return false;
            auto combined = QJsonDocument::fromJson(settings.value(0).toString().toUtf8()).object();
            for (auto field = incoming.begin(); field != incoming.end(); ++field)
                combined.insert(field.key(),field.value());
            layout = QString::fromUtf8(QJsonDocument(combined).toJson(QJsonDocument::Compact));
            settings.prepare("UPDATE ui_settings SET layout=? WHERE id=1");
            settings.addBindValue(layout);
            if (!settings.exec())
                return false;
            continue;
        }
        QHash<QString,qint64> existing;
        if (table == "places" || table == "travel_activities") {
            QSqlQuery names(db);
            if (!names.exec("SELECT id,name FROM " + table + " ORDER BY deleted DESC,id DESC"))
                return false;
            while (names.next())
                existing.insert(normalized(names.value(1).toString()), names.value(0).toLongLong());
        }
        for (const auto &value : rows) {
            auto row = value.toObject();
            const auto sourceId = row.value("id").toInteger();
            const auto name = normalized(row.value("name").toString());
            if (reuse.contains(rowKey(table,row))) {
                if (!existing.contains(name))
                    return false;
                mapped[table].insert(sourceId,existing.value(name));
                continue;
            }
            row.remove("id");
            for (auto field = row.begin(); field != row.end(); ++field) {
                if (!field.key().endsWith("_id"))
                    continue;
                const QString parent = field.key() == "trip_id" ? "trips"
                                     : field.key() == "activity_id" ? "travel_activities" : "places";
                const auto target = mapped[parent].value(field.value().toInteger());
                if (!target)
                    return false;
                field.value() = target;
            }
            if (table == "trips" && scope == "trip_stops") {
                QSqlQuery match(db);
                match.prepare("SELECT id FROM trips WHERE origin_id=? AND destination_id=? AND activity_id=? "
                              "AND started_at=? AND ended_at IS ? AND deleted=? ORDER BY id LIMIT 1");
                for (const auto &key : {"origin_id","destination_id","activity_id","started_at","ended_at","deleted"})
                    match.addBindValue(row.value(key).toVariant());
                if (!match.exec())
                    return false;
                if (match.next()) {
                    mapped[table].insert(sourceId,match.value(0).toLongLong());
                    continue;
                }
            }
            if (table == "trip_stops" && row.value("deleted").toInt() == 0) {
                QSqlQuery range(db);
                range.prepare("SELECT 1 FROM trips WHERE id=? AND deleted=0 AND started_at<=? "
                              "AND (ended_at IS NULL OR ended_at>=?)");
                range.addBindValue(row.value("trip_id").toInteger());
                range.addBindValue(row.value("occurred_at").toInteger());
                range.addBindValue(row.value("occurred_at").toInteger());
                if (!range.exec() || !range.next())
                    return false;
            }
            const auto columns = row.keys();
            QStringList parameters;
            for (int index = 0; index < columns.size(); ++index)
                parameters.append("?");
            QSqlQuery insert(db);
            if (!insert.prepare("INSERT INTO " + table + "(" + columns.join(',') +
                                ") VALUES(" + parameters.join(',') + ")"))
                return false;
            for (const auto &key : columns)
                insert.addBindValue(row.value(key).toVariant());
            if (!insert.exec())
                return false;
            const auto newId = insert.lastInsertId().toLongLong();
            mapped[table].insert(sourceId,newId);
            if (!name.isEmpty() && !existing.contains(name))
                existing.insert(name,newId);
        }
    }
    return true;
}
}

void LedgerStore::resolveImport(const QVariantList &answers)
{
    if (pendingScope.isEmpty())
        return;
    const auto scope = pendingScope;
    const auto data = pendingTables;
    const auto keys = pendingKeys;
    pendingTables = {};
    pendingScope.clear();
    pendingKeys.clear();
    if (answers.size() != keys.size()) {
        emit transferDone(tr("Import cancelled. No changes were made."), {});
        return;
    }
    QSet<QString> reuse;
    for (int index = 0; index < keys.size(); ++index) {
        if (!answers.at(index).toBool())
            reuse.insert(keys.at(index));
    }
    QString layout;
    if (!database.transaction() || !merge(database,scope,data,reuse,layout) || !database.commit()) {
        database.rollback();
        emit transferDone(tr("Import failed. Check the file and its references. No rows were imported."), {});
        return;
    }
    emit transferDone({},layout);
}
