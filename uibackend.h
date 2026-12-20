#ifndef UIBACKEND_H
#define UIBACKEND_H

#include <QObject>
#include <QThread>
#include <QVariant>
#include <QUrl>

class uiBackend : public QObject
{
    Q_OBJECT
public:
    explicit uiBackend(QObject *parent = nullptr);
    ~uiBackend() override;

    /*!
     * \brief Saves the UI layout configuration.
     * \param jsonConfig Layout configuration in JSON format.
     */
    Q_INVOKABLE void saveLayout(const QString &jsonConfig);

    Q_INVOKABLE void loadLayout();
    Q_INVOKABLE void searchPlaces(const QString &term);
    Q_INVOKABLE void savePlace(const QVariantMap &place);
    Q_INVOKABLE void removePlace(const QString &id);
    Q_INVOKABLE void searchActivities(const QString &term);
    Q_INVOKABLE void saveActivity(const QVariantMap &activity);
    Q_INVOKABLE void removeActivity(const QString &id);
    Q_INVOKABLE void loadTrips();
    Q_INVOKABLE void transfer(const QUrl &url, const QString &scope, bool importing);
    Q_INVOKABLE void resolveImport(const QVariantList &answers);
    Q_INVOKABLE void changeTrip(const QString &action, const QVariantMap &data);
    Q_INVOKABLE QVariantMap calendarMonth(qint64 seconds, bool persian, int offset) const;
    Q_INVOKABLE QString localTime(int year, int month, int day, int hour, int minute, bool persian) const;
    Q_INVOKABLE QString displayTime(qint64 seconds, bool persian) const;

signals:
    void layoutLoaded(QString json, bool ready);
    void layoutFailed();
    void placesLoaded(QVariantList places, bool success);
    void placeChanged(QString error);
    void activitiesLoaded(QVariantList rows, bool success);
    void activityChanged(QString error);
    void tripsLoaded(QVariantList rows, bool success);
    void tripChanged(QString error);
    void duplicatesFound(QVariantList conflicts);
    void transferDone(QString error, QString layout);

private:
    QThread storageThread;
    class LedgerStore *store;
};

#endif // UIBACKEND_H
