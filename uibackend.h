#ifndef UIBACKEND_H
#define UIBACKEND_H

#include <QObject>

class uiBackend : public QObject
{
    Q_OBJECT
public:
    explicit uiBackend(QObject *parent = nullptr);

signals:
};

#endif // UIBACKEND_H
