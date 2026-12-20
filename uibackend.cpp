#include "uibackend.h"
#include "ledgerstore.h"

uiBackend::uiBackend(QObject *parent)
    : QObject{parent}, store(new LedgerStore)
{
    store->moveToThread(&storageThread);
    connect(&storageThread, &QThread::finished, store, &QObject::deleteLater);
    connect(store, &LedgerStore::initialized, this, &uiBackend::layoutLoaded);
    connect(store, &LedgerStore::layoutFailed, this, &uiBackend::layoutFailed);
    connect(store, &LedgerStore::results, this, &uiBackend::placesLoaded);
    connect(store, &LedgerStore::changed, this, &uiBackend::placeChanged);
    connect(store, &LedgerStore::activitiesLoaded, this, &uiBackend::activitiesLoaded);
    connect(store, &LedgerStore::activityChanged, this, &uiBackend::activityChanged);
    connect(store, &LedgerStore::tripsLoaded, this, &uiBackend::tripsLoaded);
    connect(store, &LedgerStore::tripChanged, this, &uiBackend::tripChanged);
    connect(store, &LedgerStore::duplicatesFound, this, &uiBackend::duplicatesFound);
    connect(store, &LedgerStore::transferDone, this, &uiBackend::transferDone);
    storageThread.start();
}

uiBackend::~uiBackend()
{
    QMetaObject::invokeMethod(store, [] {}, Qt::BlockingQueuedConnection);
    storageThread.quit();
    storageThread.wait();
}

void uiBackend::transfer(const QUrl &url, const QString &scope, bool importing)
{
    QMetaObject::invokeMethod(store, &LedgerStore::transfer, url, scope, importing);
}

void uiBackend::resolveImport(const QVariantList &answers)
{
    QMetaObject::invokeMethod(store, &LedgerStore::resolveImport, answers);
}

void uiBackend::loadTrips()
{
    QMetaObject::invokeMethod(store, &LedgerStore::loadTrips);
}

void uiBackend::changeTrip(const QString &action, const QVariantMap &data)
{
    QMetaObject::invokeMethod(store, &LedgerStore::changeTrip, action, data);
}

void uiBackend::saveLayout(const QString &jsonConfig)
{
    QMetaObject::invokeMethod(store, &LedgerStore::saveLayout, jsonConfig);
}

void uiBackend::loadLayout()
{
    QMetaObject::invokeMethod(store, &LedgerStore::initialize);
}

void uiBackend::searchActivities(const QString &term)
{
    QMetaObject::invokeMethod(store, &LedgerStore::searchActivities, term);
}

void uiBackend::saveActivity(const QVariantMap &activity)
{
    QMetaObject::invokeMethod(store, &LedgerStore::saveActivity, activity);
}

void uiBackend::removeActivity(const QString &id)
{
    QMetaObject::invokeMethod(store, &LedgerStore::removeActivity, id.toLongLong());
}

void uiBackend::searchPlaces(const QString &term)
{
    QMetaObject::invokeMethod(store, &LedgerStore::search, term);
}

void uiBackend::savePlace(const QVariantMap &place)
{
    QMetaObject::invokeMethod(store, &LedgerStore::savePlace, place);
}

void uiBackend::removePlace(const QString &id)
{
    QMetaObject::invokeMethod(store, &LedgerStore::removePlace, id.toLongLong());
}
