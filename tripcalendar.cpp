#include "uibackend.h"
#include <QCalendar>
#include <QDateTime>
#include <QLocale>

namespace {
QCalendar calendarFor(bool persian)
{
    return QCalendar(persian ? QCalendar::System::Jalali : QCalendar::System::Gregorian);
}
}

QVariantMap uiBackend::calendarMonth(qint64 seconds, bool persian, int offset) const
{
    const auto calendar = calendarFor(persian);
    const QLocale locale(persian ? QLocale::Persian : QLocale::English);
    const auto local = QDateTime::fromSecsSinceEpoch(seconds);
    const auto parts = calendar.partsFromDate(local.date());
    const int absoluteMonth = parts.year * 12 + parts.month - 1 + offset;
    const int year = absoluteMonth / 12;
    const int month = absoluteMonth % 12 + 1;
    const int first = persian ? Qt::Saturday : Qt::Monday;
    QStringList weekdays;
    for (int index = 0; index < 7; ++index)
        weekdays << locale.dayName((first - 1 + index) % 7 + 1, QLocale::NarrowFormat);
    return {{"year",year}, {"month",month}, {"day",parts.day},
            {"hour",local.time().hour()}, {"minute",local.time().minute()},
            {"title",calendar.monthName(locale, month, year) + " " + QString::number(year)},
            {"weekdays",weekdays}, {"days",calendar.daysInMonth(month, year)},
            {"padding",(calendar.dateFromParts(year,month,1).dayOfWeek() - first + 7) % 7}};
}

QString uiBackend::localTime(int year, int month, int day, int hour, int minute, bool persian) const
{
    const QDateTime local(calendarFor(persian).dateFromParts(year,month,day), QTime(hour,minute),
                          QDateTime::TransitionResolution::Reject);
    return local.isValid() ? QString::number(local.toSecsSinceEpoch()) : QString();
}

QString uiBackend::displayTime(qint64 seconds, bool persian) const
{
    const QLocale locale(persian ? QLocale::Persian : QLocale::English);
    return locale.toString(QDateTime::fromSecsSinceEpoch(seconds), QStringLiteral("yyyy/MM/dd  HH:mm"),
                           calendarFor(persian));
}
