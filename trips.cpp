#include "ledgerstore.h"
#include <QDateTime>
#include <QSqlError>
#include <QSqlQuery>

void LedgerStore::loadTrips()
{
    QSqlQuery query(database);
    if (!query.exec(R"SQL(
        SELECT trips.id,origin_id,destination_id,trips.activity_id,started_at,ended_at,
               origin.name,destination.name,first_activity.name,
               stops.id,stops.place_id,stops.activity_id,stops.occurred_at,place.name,activity.name
        FROM trips
        JOIN places origin ON origin.id=origin_id
        JOIN places destination ON destination.id=destination_id
        JOIN travel_activities first_activity ON first_activity.id=trips.activity_id
        LEFT JOIN trip_stops stops ON stops.trip_id=trips.id AND stops.deleted=0
        LEFT JOIN places place ON place.id=stops.place_id
        LEFT JOIN travel_activities activity ON activity.id=stops.activity_id
        WHERE trips.deleted=0
        ORDER BY started_at DESC,trips.id DESC,stops.occurred_at,stops.id
    )SQL")) {
        emit tripsLoaded({}, false);
        return;
    }
    QVariantList rows, stops;
    QVariantMap trip;
    auto flush = [&] {
        if (!trip.isEmpty()) {
            trip.insert("stops", stops);
            rows.append(trip);
            stops.clear();
        }
    };
    while (query.next()) {
        const auto id = query.value(0).toString();
        if (trip.value("id").toString() != id) {
            flush();
            trip = {{"id", id}, {"origin", query.value(1).toString()},
                    {"destination", query.value(2).toString()}, {"activity", query.value(3).toString()},
                    {"start", query.value(4)}, {"end", query.isNull(5) ? QVariant() : query.value(5)},
                    {"originName", query.value(6)}, {"destinationName", query.value(7)},
                    {"activityName", query.value(8)}};
        }
        if (!query.isNull(9))
            stops.append(QVariantMap{{"id", query.value(9).toString()}, {"place", query.value(10).toString()},
                         {"activity", query.value(11).toString()}, {"time", query.value(12)},
                         {"placeName", query.value(13)}, {"activityName", query.value(14)}});
    }
    flush();
    emit tripsLoaded(rows, !query.lastError().isValid());
}

void LedgerStore::changeTrip(const QString &action, const QVariantMap &data)
{
    if (!database.transaction()) {
        emit tripChanged(tr("Local storage is busy. Try again."));
        return;
    }
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    const auto trip = data.value("trip").toLongLong();
    const auto stop = data.value("stop").toLongLong();
    const auto place = data.value("place").toLongLong();
    const auto destination = data.value("destination").toLongLong();
    const auto activity = data.value("activity").toLongLong();
    bool validTime = false;
    const auto time = data.value("time").toLongLong(&validTime);
    auto run = [&](const QString &sql, const QVariantList &args) {
        QSqlQuery query(database);
        if (!query.prepare(sql))
            return false;
        for (const auto &value : args)
            query.addBindValue(value);
        return query.exec() && query.numRowsAffected() == 1;
    };
    bool ok = false;
    QString error = tr("Could not save. Check the selected places, activity and time range.");
    if (action == "deleteTrip") {
        ok = run("UPDATE trips SET deleted=1,updated_at=? WHERE id=? AND deleted=0", {now, trip});
        if (ok) {
            QSqlQuery query(database);
            query.prepare("UPDATE trip_stops SET deleted=1,updated_at=? WHERE trip_id=? AND deleted=0");
            query.addBindValue(now);
            query.addBindValue(trip);
            ok = query.exec();
        }
    } else if (action == "deleteStop") {
        ok = run("UPDATE trip_stops SET deleted=1,updated_at=? WHERE id=? AND trip_id=? AND deleted=0",
                 {now,stop,trip});
    } else if (!validTime) {
        error = tr("Select a valid local date and time.");
    } else if (action == "create") {
        ok = run(R"SQL(INSERT INTO trips(origin_id,destination_id,activity_id,started_at,created_at,updated_at)
            SELECT ?,?,?,?,?,? WHERE EXISTS(SELECT 1 FROM places WHERE id=? AND deleted=0)
            AND EXISTS(SELECT 1 FROM places WHERE id=? AND deleted=0)
            AND EXISTS(SELECT 1 FROM travel_activities WHERE id=? AND deleted=0))SQL",
            {place,destination,activity,time,now,now,place,destination,activity});
    } else if (action == "edit") {
        ok = run(R"SQL(UPDATE trips SET origin_id=?,destination_id=?,activity_id=?,started_at=?,updated_at=?
            WHERE id=? AND deleted=0 AND (ended_at IS NULL OR ended_at>=?)
            AND NOT EXISTS(SELECT 1 FROM trip_stops WHERE trip_id=trips.id AND deleted=0 AND occurred_at<?)
            AND (origin_id=? OR EXISTS(SELECT 1 FROM places WHERE id=? AND deleted=0))
            AND (destination_id=? OR EXISTS(SELECT 1 FROM places WHERE id=? AND deleted=0))
            AND (activity_id=? OR EXISTS(SELECT 1 FROM travel_activities WHERE id=? AND deleted=0)))SQL",
            {place,destination,activity,time,now,trip,time,time,place,place,destination,destination,activity,activity});
    } else if (action == "finish") {
        ok = run(R"SQL(UPDATE trips SET ended_at=?,updated_at=? WHERE id=? AND deleted=0 AND started_at<=?
            AND NOT EXISTS(SELECT 1 FROM trip_stops WHERE trip_id=trips.id AND deleted=0 AND occurred_at>?))SQL",
            {time,now,trip,time,time});
        error = tr("Arrival must be at or after departure and all stops.");
    } else if (action == "addStop") {
        ok = run(R"SQL(INSERT INTO trip_stops(trip_id,place_id,activity_id,occurred_at,created_at,updated_at)
            SELECT id,?,?,?,?,? FROM trips WHERE id=? AND deleted=0 AND ended_at IS NULL AND started_at<=?
            AND EXISTS(SELECT 1 FROM places WHERE id=? AND deleted=0)
            AND EXISTS(SELECT 1 FROM travel_activities WHERE id=? AND deleted=0))SQL",
            {place,activity,time,now,now,trip,time,place,activity});
    } else if (action == "editStop") {
        ok = run(R"SQL(UPDATE trip_stops SET place_id=?,activity_id=?,occurred_at=?,updated_at=?
            WHERE id=? AND trip_id=? AND deleted=0
            AND EXISTS(SELECT 1 FROM trips WHERE id=? AND deleted=0 AND started_at<=? AND (ended_at IS NULL OR ended_at>=?))
            AND (place_id=? OR EXISTS(SELECT 1 FROM places WHERE id=? AND deleted=0))
            AND (activity_id=? OR EXISTS(SELECT 1 FROM travel_activities WHERE id=? AND deleted=0)))SQL",
            {place,activity,time,now,stop,trip,trip,time,time,place,place,activity,activity});
    }
    if (ok && (action == "addStop" || action == "editStop" || action == "deleteStop"))
        ok = run("UPDATE trips SET updated_at=? WHERE id=? AND deleted=0", {now,trip});
    if (ok && database.commit()) {
        emit tripChanged({});
        loadTrips();
    } else {
        database.rollback();
        emit tripChanged(error);
    }
}
