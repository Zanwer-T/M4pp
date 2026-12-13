/*
 * Copyright (C) 2020-2022 Roy Qu (royqh1979@gmail.com)
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */
#include <QMenu>
#include <QPainter>
#include <QStyleOptionTab>
#include <QSvgRenderer>
#include <QTabBar>
#include "lightfusionstyle.h"
#include "../settings.h"

LightFusionStyle::LightFusionStyle():QProxyStyle("fusion")
{

}

void LightFusionStyle::drawPrimitive(PrimitiveElement pe, const QStyleOption *opt, QPainter *p, const QWidget *w) const
{
    if (pe == PE_IndicatorTabClose) {
        p->save();
        p->setRenderHint(QPainter::Antialiasing, true);
        const int pillSize = qMax(14, qMin(opt->rect.width() - 6, opt->rect.height() - 2));
        QRect closeRect(
            opt->rect.left() + 1,
            opt->rect.top() + (opt->rect.height() - pillSize) / 2 + 2,
            pillSize,
            pillSize
        );
        if (closeRect.bottom() > opt->rect.bottom())
            closeRect.moveBottom(opt->rect.bottom());
        if ((opt->state & State_Enabled) && (opt->state & State_MouseOver)) {
            QColor hoverFill = opt->palette.highlight().color();
            hoverFill.setAlpha(65);
            p->setPen(Qt::NoPen);
            p->setBrush(hoverFill);
            p->drawRoundedRect(closeRect, 4.0, 4.0);
        }
        qreal iconSz = qMax<qreal>(9.0, pointToPixel(pSettings->environment().interfaceFontSize()) * 0.66);
        iconSz = qMin<qreal>(iconSz, qMax<qreal>(8.0, pillSize - 4.0));
        QRectF iconRect(
            closeRect.center().x() - iconSz / 2.0 + 0.5,
            closeRect.center().y() - iconSz / 2.0 + 0.5,
            iconSz,
            iconSz
        );
        QSvgRenderer renderer(QStringLiteral(":/icons/images/light-close.svg"));
        renderer.render(p, iconRect);
        p->restore();
        return;
    }
    QProxyStyle::drawPrimitive(pe, opt, p, w);
}

int LightFusionStyle::pixelMetric(PixelMetric metric, const QStyleOption *option, const QWidget *widget) const
{
    switch ( metric ) {
    case QStyle::PM_SmallIconSize:
        if (widget && qobject_cast<const QMenu*>(widget))
            return qMax(12, qRound(pointToPixel(pSettings->environment().interfaceFontSize()) * 0.84));
        return pointToPixel(pSettings->environment().interfaceFontSize());
    case QStyle::PM_TabCloseIndicatorHeight:
        return qMax(20, qRound(pointToPixel(pSettings->environment().interfaceFontSize()) * 1.35));
    case QStyle::PM_TabCloseIndicatorWidth:
        return qMax(24, qRound(pointToPixel(pSettings->environment().interfaceFontSize()) * 1.65));
    default:
        return QProxyStyle::pixelMetric( metric, option, widget );
    }
}

QRect LightFusionStyle::subElementRect(SubElement element, const QStyleOption *option, const QWidget *widget) const
{
    QRect r = QProxyStyle::subElementRect(element, option, widget);
    if (element == SE_TabBarTabRightButton) {
        if (const QStyleOptionTab *tab = qstyleoption_cast<const QStyleOptionTab *>(option)) {
            if (tab->shape == QTabBar::RoundedNorth || tab->shape == QTabBar::RoundedSouth) {
                const int inset = (tab->direction == Qt::RightToLeft) ? 6 : -6;
                r.translate(inset, 0);
            }
        }
    }
    return r;
}
