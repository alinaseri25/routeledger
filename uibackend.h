#ifndef UIBACKEND_H
#define UIBACKEND_H

#include <QObject>

class uiBackend : public QObject
{
    Q_OBJECT
public:
    explicit uiBackend(QObject *parent = nullptr);

    /*!
     * \brief Saves the UI layout configuration.
     * \param jsonConfig Layout configuration in JSON format.
     */
    Q_INVOKABLE void saveLayout(const QString &jsonConfig);

    /*!
     * \brief Loads the previously saved UI layout configuration.
     * \return Stored layout configuration as a JSON string.
     */
    Q_INVOKABLE QString loadLayout();

signals:
};

#endif // UIBACKEND_H
