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
#include "environmentappearancewidget.h"
#include "ui_environmentappearancewidget.h"

#include <QAbstractItemView>
#include <QApplication>
#include <QEvent>
#include <QGridLayout>
#include <QMessageBox>
#include <QPainter>
#include <QPainterPath>
#include <QPixmap>
#include <QStyleFactory>
#include "../settings.h"
#include "../mainwindow.h"
#include "../thememanager.h"
#include "../colorscheme.h"
#include "../iconsmanager.h"

struct ThemePreviewPalette {
    QString themeName;
    QString schemeName;
    bool isDark = true;
    QString uiFontFamily;
    int uiFontSize = 10;

    // Chrome colors from AppTheme
    QColor windowBg;
    QColor panelBg;
    QColor borderColor;
    QColor textColor;
    QColor mutedText;
    QColor buttonBg;
    QColor accentColor;
    QColor accentText;

    // Editor colors from ColorScheme
    QColor editorBg;
    QColor editorFg;
    QColor gutterBg;
    QColor gutterFg;
    QColor activeLineBg;
    QColor selectionBg;
    QColor preprocFg;
    QColor commentFg;
    QColor keywordFg;
    QColor typeFg;
    QColor funcFg;
    QColor numberFg;
    QColor stringFg;
    QColor varFg;
};

static QColor safeColor(const QColor &c, const QColor &fallback)
{
    return c.isValid() ? c : fallback;
}

static ThemePreviewPalette buildPreviewPalette(const PAppTheme &appTheme,
                                               const QString &uiFontFamily,
                                               int uiFontSize)
{
    ThemePreviewPalette p;
    p.uiFontFamily = uiFontFamily.isEmpty() ? QStringLiteral("Segoe UI") : uiFontFamily;
    p.uiFontSize = std::clamp(uiFontSize, 8, 16);

    if (!appTheme)
        return p;

    p.themeName = appTheme->displayName();
    p.schemeName = appTheme->defaultColorScheme();

    const QPalette pal = appTheme->palette();
    p.windowBg = safeColor(appTheme->color(AppTheme::PaletteWindow), pal.color(QPalette::Window));
    p.panelBg = safeColor(appTheme->color(AppTheme::PaletteBase), pal.color(QPalette::Base));
    p.textColor = safeColor(appTheme->color(AppTheme::PaletteWindowText), pal.color(QPalette::WindowText));
    p.buttonBg = safeColor(appTheme->color(AppTheme::PaletteButton), pal.color(QPalette::Button));
    p.accentColor = safeColor(appTheme->color(AppTheme::PaletteHighlight), pal.color(QPalette::Highlight));
    p.accentText = safeColor(appTheme->color(AppTheme::PaletteHighlightedText), pal.color(QPalette::HighlightedText));
    p.isDark = (p.windowBg.lightness() < 128);

    p.borderColor = safeColor(appTheme->color(AppTheme::PaletteMid),
                              p.isDark ? p.windowBg.lighter(145) : p.windowBg.darker(122));
    if (p.isDark && p.borderColor.lightness() < 36)
        p.borderColor = QColor(p.accentColor.red(), p.accentColor.green(), p.accentColor.blue(), 165);
    p.mutedText = p.isDark ? p.textColor.darker(135) : p.textColor.lighter(155);

    // Editor fallback colors derived from theme
    p.editorBg = p.panelBg;
    p.editorFg = safeColor(appTheme->color(AppTheme::PaletteText), p.textColor);
    p.gutterBg = p.isDark ? p.editorBg.darker(115) : p.windowBg;
    p.gutterFg = p.mutedText;
    p.activeLineBg = p.isDark ? p.editorBg.lighter(120) : p.editorBg.darker(104);
    p.selectionBg = QColor(p.accentColor.red(), p.accentColor.green(), p.accentColor.blue(), 110);
    p.preprocFg = p.isDark ? QColor("#c586c0") : QColor("#7c3aed");
    p.commentFg = p.isDark ? QColor("#6a9955") : QColor("#64748b");
    p.keywordFg = p.isDark ? QColor("#569cd6") : QColor("#1d4ed8");
    p.typeFg    = p.isDark ? QColor("#4ec9b0") : QColor("#0284c7");
    p.funcFg    = p.isDark ? QColor("#dcdcaa") : QColor("#7c2d12");
    p.numberFg  = p.isDark ? QColor("#b5cea8") : QColor("#b45309");
    p.stringFg  = p.isDark ? QColor("#ce9178") : QColor("#15803d");
    p.varFg     = p.isDark ? QColor("#9cdcfe") : QColor("#0f172a");

    // Pull exact syntax colors from the theme's paired ColorScheme!
    if (pMainWindow && pMainWindow->colorManager() && !p.schemeName.isEmpty()) {
        PColorScheme scheme = pMainWindow->colorManager()->get(p.schemeName);
        if (scheme) {
            const auto items = scheme->items();
            auto fgOf = [&](const QString &k, const QColor &fb) -> QColor {
                auto it = items.find(k);
                if (it != items.end() && it.value() && it.value()->foreground().isValid())
                    return it.value()->foreground();
                return fb;
            };
            auto bgOf = [&](const QString &k, const QColor &fb) -> QColor {
                auto it = items.find(k);
                if (it != items.end() && it.value() && it.value()->background().isValid())
                    return it.value()->background();
                return fb;
            };

            p.editorBg     = bgOf(QStringLiteral("Editor Text"), p.editorBg);
            p.editorFg     = fgOf(QStringLiteral("Editor Text"), p.editorFg);
            p.gutterBg     = bgOf(QStringLiteral("Gutter"), p.gutterBg);
            p.gutterFg     = fgOf(QStringLiteral("Gutter"), p.gutterFg);
            p.activeLineBg = bgOf(QStringLiteral("Active Line"), p.activeLineBg);
            p.selectionBg  = bgOf(QStringLiteral("Selected text"), p.selectionBg);
            p.preprocFg    = fgOf(QStringLiteral("Preprocessor"), p.preprocFg);
            p.commentFg    = fgOf(QStringLiteral("Comment"), p.commentFg);
            p.keywordFg    = fgOf(QStringLiteral("Reserved Word"), p.keywordFg);
            p.typeFg       = fgOf(QStringLiteral("Reserve Word for Types"), p.keywordFg);
            p.funcFg       = fgOf(QStringLiteral("Function"), p.funcFg);
            p.numberFg     = fgOf(QStringLiteral("Number"), p.numberFg);
            p.stringFg     = fgOf(QStringLiteral("String"), p.stringFg);
            p.varFg        = fgOf(QStringLiteral("Local Variable"), p.editorFg);
        }
    }

    return p;
}

class ThemePreviewWidget : public QWidget
{
public:
    explicit ThemePreviewWidget(QWidget *parent = nullptr)
        : QWidget(parent)
    {
        setMinimumHeight(176);
        setMaximumHeight(210);
        setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Preferred);
    }

    void setPreview(const ThemePreviewPalette &pal)
    {
        mPal = pal;
        update();
    }

protected:
    void paintEvent(QPaintEvent *) override
    {
        QPainter painter(this);
        painter.setRenderHint(QPainter::Antialiasing, true);
        painter.setRenderHint(QPainter::TextAntialiasing, true);

        const QRectF full = QRectF(rect()).adjusted(1, 2, -1, -2);
        if (full.width() < 120 || full.height() < 120)
            return;

        // Outer label row above preview frame
        const qreal headerH = 19.0;
        QFont uiFont(mPal.uiFontFamily);
        uiFont.setPixelSize(11);
        QFont uiBold = uiFont;
        uiBold.setBold(true);

        painter.setFont(uiBold);
        painter.setPen(palette().color(QPalette::WindowText));
        const QString titleStr = mPal.themeName.isEmpty()
            ? tr("Live Theme Preview")
            : tr("Live Theme Preview — %1").arg(mPal.themeName);
        painter.drawText(QRectF(full.left() + 2, full.top(), full.width() * 0.65, headerH),
                         Qt::AlignVCenter | Qt::AlignLeft, titleStr);

        // Right-side swatches summary (5 mini color dots)
        const QColor dots[5] = {
            mPal.windowBg, mPal.editorBg, mPal.accentColor, mPal.keywordFg, mPal.stringFg
        };
        qreal dx = full.right() - 6;
        for (int i = 4; i >= 0; --i) {
            dx -= 14;
            QRectF dotR(dx, full.top() + 5, 11, 11);
            painter.setBrush(dots[i]);
            painter.setPen(QPen(mPal.borderColor, 1.0));
            painter.drawEllipse(dotR);
            dx -= 4;
        }
        QFont smallFont = uiFont;
        smallFont.setPixelSize(10);
        painter.setFont(smallFont);
        painter.setPen(palette().color(QPalette::PlaceholderText));
        const QString badge = mPal.schemeName.isEmpty()
            ? (mPal.isDark ? tr("Dark") : tr("Light"))
            : QStringLiteral("%1 • %2").arg(mPal.isDark ? tr("Dark") : tr("Light"), mPal.schemeName);
        painter.drawText(QRectF(full.left(), full.top(), dx - full.left() - 8, headerH),
                         Qt::AlignVCenter | Qt::AlignRight, badge);

        // Mini IDE window frame
        const QRectF winRect(full.left(), full.top() + headerH + 4, full.width(), full.height() - headerH - 4);
        QPainterPath clip;
        clip.addRoundedRect(winRect, 8.0, 8.0);
        painter.save();
        painter.setClipPath(clip);

        // Fill window base
        painter.fillRect(winRect, mPal.windowBg);

        // 1. Mini Titlebar (19px)
        const qreal titleH = 19.0;
        const QRectF titleRect(winRect.left(), winRect.top(), winRect.width(), titleH);
        const QColor titleBg = (mPal.windowBg.lightness() < 12)
            ? QColor(10, 14, 24)
            : (mPal.isDark ? mPal.windowBg.darker(118) : mPal.windowBg.darker(104));
        painter.fillRect(titleRect, titleBg);
        // Accent app badge dot
        painter.setBrush(mPal.accentColor);
        painter.setPen(Qt::NoPen);
        painter.drawRoundedRect(QRectF(titleRect.left() + 9, titleRect.top() + 5, 9, 9), 2.5, 2.5);
        painter.setFont(smallFont);
        painter.setPen(mPal.textColor);
        painter.drawText(QRectF(titleRect.left() + 24, titleRect.top(), titleRect.width() - 80, titleH),
                         Qt::AlignVCenter | Qt::AlignLeft,
                         QStringLiteral("main.cpp — M4++ (%1)").arg(mPal.themeName));
        // Window control dots
        for (int i = 0; i < 3; ++i) {
            painter.setBrush(mPal.mutedText);
            painter.drawEllipse(QPointF(titleRect.right() - 36 + i * 11, titleRect.center().y()), 2.2, 2.2);
        }

        // 2. Mini Slim JetBrains Toolbar (21px)
        const qreal tbH = 21.0;
        const QRectF tbRect(winRect.left(), titleRect.bottom(), winRect.width(), tbH);
        painter.fillRect(tbRect, mPal.windowBg);
        painter.setPen(QPen(mPal.borderColor, 1.0));
        painter.drawLine(QPointF(tbRect.left(), tbRect.bottom()), QPointF(tbRect.right(), tbRect.bottom()));

        // Compact secondary buttons
        qreal bx = tbRect.left() + 8;
        for (int i = 0; i < 4; ++i) {
            painter.setBrush(mPal.buttonBg);
            painter.setPen(QPen(mPal.borderColor, 0.8));
            painter.drawRoundedRect(QRectF(bx, tbRect.top() + 3, 15, 14), 3.0, 3.0);
            bx += 19;
        }
        // Compiler selector pill
        QRectF compRect(bx + 6, tbRect.top() + 3, 114, 14);
        painter.setBrush(mPal.panelBg);
        painter.setPen(QPen(mPal.borderColor, 0.9));
        painter.drawRoundedRect(compRect, 3.5, 3.5);
        QFont microFont = uiFont;
        microFont.setPixelSize(9);
        painter.setFont(microFont);
        painter.setPen(mPal.mutedText);
        painter.drawText(compRect.adjusted(6, 0, -6, 0), Qt::AlignVCenter | Qt::AlignLeft,
                         QStringLiteral("MinGW GCC 64-bit"));

        // Primary Accent Run button
        QRectF runRect(compRect.right() + 7, tbRect.top() + 3, 44, 14);
        painter.setBrush(mPal.accentColor);
        painter.setPen(Qt::NoPen);
        painter.drawRoundedRect(runRect, 3.5, 3.5);
        painter.setPen(mPal.accentText);
        painter.drawText(runRect, Qt::AlignCenter, QStringLiteral("▶ Run"));

        // 3. Mini Status Bar (18px at bottom)
        const qreal sbH = 18.0;
        const QRectF sbRect(winRect.left(), winRect.bottom() - sbH, winRect.width(), sbH);
        painter.fillRect(sbRect, titleBg);
        painter.setPen(QPen(mPal.borderColor, 1.0));
        painter.drawLine(QPointF(sbRect.left(), sbRect.top()), QPointF(sbRect.right(), sbRect.top()));
        painter.setFont(microFont);
        painter.setPen(mPal.mutedText);
        painter.drawText(sbRect.adjusted(8, 0, -90, 0), Qt::AlignVCenter | Qt::AlignLeft,
                         QStringLiteral("Ready • 0 errors • Font: %1 %2pt").arg(mPal.uiFontFamily).arg(mPal.uiFontSize));
        // VIM NORMAL mini pill
        QRectF vimPill(sbRect.right() - 78, sbRect.top() + 2.5, 70, 13);
        painter.setBrush(mPal.accentColor);
        painter.setPen(Qt::NoPen);
        painter.drawRoundedRect(vimPill, 3.0, 3.0);
        painter.setPen(mPal.accentText);
        painter.drawText(vimPill, Qt::AlignCenter, QStringLiteral("VIM · NORMAL"));

        // 4. Middle Body: Left Icon Rail (22px) + Explorer (108px) + Editor Area
        const qreal bodyTop = tbRect.bottom() + 1;
        const qreal bodyH = sbRect.top() - bodyTop;

        // Left Icon Stripe
        const qreal railW = 22.0;
        const QRectF railRect(winRect.left(), bodyTop, railW, bodyH);
        painter.fillRect(railRect, titleBg);
        painter.setPen(QPen(mPal.borderColor, 1.0));
        painter.drawLine(QPointF(railRect.right(), railRect.top()), QPointF(railRect.right(), railRect.bottom()));
        for (int i = 0; i < 4; ++i) {
            QRectF pill(railRect.left() + 4, railRect.top() + 5 + i * 20, 14, 14);
            if (i == 0) {
                painter.fillRect(QRectF(railRect.left() + 1, pill.top() + 1, 2.5, pill.height() - 2), mPal.accentColor);
                QColor softAccent = mPal.accentColor;
                softAccent.setAlpha(65);
                painter.setBrush(softAccent);
                painter.setPen(Qt::NoPen);
                painter.drawRoundedRect(pill, 3.5, 3.5);
                painter.setBrush(mPal.accentColor);
                painter.drawRoundedRect(pill.adjusted(4, 4, -4, -4), 1.5, 1.5);
            } else {
                painter.setBrush(mPal.mutedText);
                painter.setPen(Qt::NoPen);
                painter.drawRoundedRect(pill.adjusted(4, 4, -4, -4), 1.5, 1.5);
            }
        }

        // Mini Explorer Sidebar
        const qreal expW = std::min<qreal>(110.0, winRect.width() * 0.24);
        const QRectF expRect(railRect.right() + 1, bodyTop, expW, bodyH);
        painter.fillRect(expRect, mPal.windowBg);
        painter.setPen(QPen(mPal.borderColor, 1.0));
        painter.drawLine(QPointF(expRect.right(), expRect.top()), QPointF(expRect.right(), expRect.bottom()));

        painter.setFont(microFont);
        painter.setPen(mPal.mutedText);
        painter.drawText(QRectF(expRect.left() + 8, expRect.top() + 3, expW - 12, 13),
                         Qt::AlignVCenter | Qt::AlignLeft, QStringLiteral("EXPLORER"));

        const QStringList files = {
            QStringLiteral("▾ src/"),
            QStringLiteral("   main.cpp"),
            QStringLiteral("   solver.hpp"),
            QStringLiteral("   utils.cpp")
        };
        for (int i = 0; i < files.size(); ++i) {
            QRectF row(expRect.left() + 4, expRect.top() + 17 + i * 16, expW - 8, 15);
            if (i == 1) {
                painter.setBrush(mPal.accentColor);
                painter.setPen(Qt::NoPen);
                painter.drawRoundedRect(row, 4.0, 4.0);
                painter.setPen(mPal.accentText);
            } else {
                painter.setPen(i == 0 ? mPal.textColor : mPal.mutedText);
            }
            painter.drawText(row.adjusted(5, 0, -4, 0), Qt::AlignVCenter | Qt::AlignLeft, files[i]);
        }

        // 5. Editor Panel (Tab Bar + Gutter + Syntax-Highlighted Code)
        const QRectF edArea(expRect.right() + 1, bodyTop, winRect.right() - expRect.right() - 1, bodyH);
        const qreal tabH = 19.0;
        const QRectF tabBarRect(edArea.left(), edArea.top(), edArea.width(), tabH);
        painter.fillRect(tabBarRect, titleBg);

        // Active Tab
        const QRectF activeTab(tabBarRect.left(), tabBarRect.top(), 82, tabH);
        painter.fillRect(activeTab, mPal.editorBg);
        painter.fillRect(QRectF(activeTab.left(), activeTab.bottom() - 2.0, activeTab.width(), 2.0), mPal.accentColor);
        painter.setPen(mPal.editorFg);
        painter.drawText(activeTab.adjusted(8, 0, -6, 0), Qt::AlignVCenter | Qt::AlignLeft, QStringLiteral("main.cpp"));

        // Inactive Tab
        const QRectF inactiveTab(activeTab.right() + 2, tabBarRect.top(), 74, tabH);
        painter.setPen(mPal.mutedText);
        painter.drawText(inactiveTab.adjusted(8, 0, -4, 0), Qt::AlignVCenter | Qt::AlignLeft, QStringLiteral("solver.hpp"));

        // Code Canvas
        const QRectF codeArea(edArea.left(), tabBarRect.bottom(), edArea.width(), edArea.height() - tabH);
        painter.fillRect(codeArea, mPal.editorBg);

        const qreal gutterW = 24.0;
        const QRectF gutterRect(codeArea.left(), codeArea.top(), gutterW, codeArea.height());
        painter.fillRect(gutterRect, mPal.gutterBg);

        QFont monoFont(QStringLiteral("Cascadia Code"));
        monoFont.setStyleHint(QFont::Monospace);
        monoFont.setPixelSize(10);
        const QFontMetrics fm(monoFont);
        const qreal lineH = 14.5;
        const qreal codeX = gutterRect.right() + 7;

        struct Seg { QString txt; QColor col; bool italic = false; bool selected = false; };
        const QList<QList<Seg>> lines = {
            { {QStringLiteral("#include "), mPal.preprocFg}, {QStringLiteral("<iostream>"), mPal.stringFg} },
            { {QStringLiteral("// Instant preview of selected M4++ theme"), mPal.commentFg, true} },
            { {QStringLiteral("int "), mPal.typeFg}, {QStringLiteral("main"), mPal.funcFg}, {QStringLiteral("() {"), mPal.editorFg} },
            { {QStringLiteral("    int "), mPal.typeFg}, {QStringLiteral("score"), mPal.varFg, false, true}, {QStringLiteral(" = "), mPal.editorFg}, {QStringLiteral("42"), mPal.numberFg}, {QStringLiteral("; "), mPal.editorFg}, {QStringLiteral("\"M4++\""), mPal.stringFg} },
            { {QStringLiteral("    return "), mPal.keywordFg}, {QStringLiteral("0"), mPal.numberFg}, {QStringLiteral("; }"), mPal.editorFg} }
        };

        for (int i = 0; i < lines.size(); ++i) {
            const qreal y = codeArea.top() + 3 + i * lineH;
            if (y + lineH > codeArea.bottom() + 1)
                break;

            if (i == 3) {
                painter.fillRect(QRectF(gutterRect.right(), y, codeArea.width() - gutterW, lineH), mPal.activeLineBg);
            }

            // Gutter line number
            painter.setFont(monoFont);
            painter.setPen(i == 3 ? mPal.editorFg : mPal.gutterFg);
            painter.drawText(QRectF(gutterRect.left(), y, gutterW - 5, lineH),
                             Qt::AlignVCenter | Qt::AlignRight, QString::number(i + 1));

            qreal cx = codeX;
            for (const Seg &seg : lines[i]) {
                QFont f = monoFont;
                f.setItalic(seg.italic);
                painter.setFont(f);
                const qreal segW = fm.horizontalAdvance(seg.txt);
                if (seg.selected) {
                    painter.fillRect(QRectF(cx - 1, y + 1, segW + 2, lineH - 2), mPal.selectionBg);
                }
                painter.setPen(seg.col);
                painter.drawText(QRectF(cx, y, segW + 4, lineH), Qt::AlignVCenter | Qt::AlignLeft, seg.txt);
                cx += segW;
            }
        }

        painter.restore();

        // Crisp outer frame border
        painter.setPen(QPen(mPal.borderColor, 1.2));
        painter.setBrush(Qt::NoBrush);
        painter.drawRoundedRect(winRect, 8.0, 8.0);
    }

private:
    ThemePreviewPalette mPal;
};

EnvironmentAppearanceWidget::EnvironmentAppearanceWidget(const QString& name, const QString& group,IconsManager *iconsManager,  QWidget *parent) :
    SettingsWidget(name,group,iconsManager,parent),
    ui(new Ui::EnvironmentAppearanceWidget)
{
    ui->setupUi(this);

    ui->cbTheme->setMinimumWidth(220);
    ui->cbTheme->setIconSize(QSize(24, 14));
    ui->cbTheme->setMaxVisibleItems(16);

    // Insert the Live Theme Preview Card directly below the Appearance controls!
    mThemePreview = new ThemePreviewWidget(this);
    if (auto *grid = qobject_cast<QGridLayout*>(layout())) {
        grid->setVerticalSpacing(5);
        grid->setContentsMargins(9, 6, 9, 6);
        grid->removeItem(ui->verticalSpacer);
        grid->addWidget(mThemePreview, 8, 0, 1, 2);
        grid->addItem(ui->verticalSpacer, 9, 0, 1, 2);
        grid->setRowStretch(8, 1);
        grid->setRowStretch(9, 0);
    }

    // Live-preview theme even while hovering/scrolling inside the dropdown!
    connect(ui->cbTheme, QOverload<int>::of(&QComboBox::highlighted), this, [this](int idx) {
        if (idx >= 0 && idx < ui->cbTheme->count())
            updateThemePreview(ui->cbTheme->itemData(idx).toString());
    });
    if (ui->cbTheme->view()) {
        ui->cbTheme->view()->installEventFilter(this);
    }
    connect(ui->cbFont, &QFontComboBox::currentFontChanged, this, [this](const QFont &) {
        updateThemePreview(ui->cbTheme->currentData().toString());
    });
    connect(ui->spinFontSize, QOverload<int>::of(&QSpinBox::valueChanged), this, [this](int) {
        updateThemePreview(ui->cbTheme->currentData().toString());
    });
}

EnvironmentAppearanceWidget::~EnvironmentAppearanceWidget()
{
    delete ui;
}

bool EnvironmentAppearanceWidget::eventFilter(QObject *watched, QEvent *event)
{
    if (ui->cbTheme && watched == ui->cbTheme->view() && event->type() == QEvent::Hide) {
        updateThemePreview(ui->cbTheme->currentData().toString());
    }
    return SettingsWidget::eventFilter(watched, event);
}

QIcon EnvironmentAppearanceWidget::makeThemeSwatchIcon(const PAppTheme &appTheme) const
{
    QPixmap pm(24, 14);
    pm.fill(Qt::transparent);
    if (!appTheme)
        return QIcon(pm);

    ThemePreviewPalette p = buildPreviewPalette(appTheme, QString(), 10);

    QPainter painter(&pm);
    painter.setRenderHint(QPainter::Antialiasing, true);

    QPainterPath clip;
    clip.addRoundedRect(QRectF(0.5, 0.5, 23.0, 13.0), 3.0, 3.0);
    painter.setClipPath(clip);

    // 3 color bands: Window BG (left) | Editor BG (center) | Accent (right)
    painter.fillRect(QRectF(0, 0, 8, 14), p.windowBg);
    painter.fillRect(QRectF(8, 0, 10, 14), p.editorBg);
    painter.fillRect(QRectF(18, 0, 6, 14), p.accentColor);

    painter.setClipping(false);
    painter.setPen(QPen(p.isDark ? QColor(255, 255, 255, 95) : QColor(0, 0, 0, 90), 1.0));
    painter.setBrush(Qt::NoBrush);
    painter.drawRoundedRect(QRectF(0.5, 0.5, 23.0, 13.0), 3.0, 3.0);
    return QIcon(pm);
}

void EnvironmentAppearanceWidget::updateThemePreview(const QString &themeKey)
{
    if (!mThemePreview)
        return;
    PAppTheme appTheme = mThemesByName.value(themeKey);
    if (!appTheme && !themeKey.isEmpty()) {
        ThemeManager themeManager;
        appTheme = themeManager.theme(themeKey);
    }
    if (!appTheme)
        return;
    mThemePreview->setPreview(buildPreviewPalette(
        appTheme,
        ui->cbFont->currentFont().family(),
        ui->spinFontSize->value()));
}

void EnvironmentAppearanceWidget::doLoad()
{
    for (int i=0; i<ui->cbTheme->count();i++) {
        if (ui->cbTheme->itemData(i) == pSettings->environment().theme()) {
            ui->cbTheme->setCurrentIndex(i);
            break;
        }
    }
    ui->cbFont->setCurrentFont(QFont(pSettings->environment().interfaceFont()));
    ui->spinFontSize->setValue(pSettings->environment().interfaceFontSize());
    for (int i=0; i<ui->cbIconSet->count();i++) {
        if (ui->cbIconSet->itemData(i) == pSettings->environment().iconSet()) {
            ui->cbIconSet->setCurrentIndex(i);
            break;
        }
    }
    ui->spinZoomFactor->setValue(pSettings->environment().iconZoomFactor());
    ui->chkUseCustomIconSet->setChecked(pSettings->environment().useCustomIconSet());

    for (int i=0;i<ui->cbLanguage->count();i++) {
        if (ui->cbLanguage->itemData(i) == pSettings->environment().language()) {
            ui->cbLanguage->setCurrentIndex(i);
            break;
        }
    }
    ui->chkComboboxWheel->setChecked(pSettings->environment().comboboxWheel());
    updateThemePreview(ui->cbTheme->currentData().toString());
}

void EnvironmentAppearanceWidget::doSave()
{
    const QString selectedTheme = ui->cbTheme->currentData().toString();
    const bool themeChanged = (pSettings->environment().theme() != selectedTheme);
    PAppTheme appTheme = mThemesByName.value(selectedTheme);
    if (!appTheme) {
        ThemeManager themeManager;
        appTheme = themeManager.theme(selectedTheme);
    }
    if (themeChanged && appTheme && !appTheme->defaultColorScheme().isEmpty()) {
        pSettings->editor().setColorScheme(appTheme->defaultColorScheme());
        pSettings->editor().save();
    }
    pSettings->environment().setTheme(selectedTheme);
    pSettings->environment().setInterfaceFont(ui->cbFont->currentFont().family());
    pSettings->environment().setInterfaceFontSize(ui->spinFontSize->value());
    pSettings->environment().setLanguage(ui->cbLanguage->currentData().toString());
    pSettings->environment().setIconSet(ui->cbIconSet->currentData().toString());
    pSettings->environment().setIconZoomFactor(ui->spinZoomFactor->value());

    pSettings->environment().setUseCustomIconSet(ui->chkUseCustomIconSet->isChecked());
    pSettings->environment().setComboboxWheel(ui->chkComboboxWheel->isChecked());

    pSettings->environment().save();
    pMainWindow->applySettings();
}

void EnvironmentAppearanceWidget::updateIcons(const QSize & size)
{
    Q_UNUSED(size);
    iconsManager()->setIcon(ui->btnCustomize, IconsManager::ACTION_EDIT_COPY);
    iconsManager()->setIcon(ui->btnOpenCustomThemeFolder, IconsManager::ACTION_MISC_FOLDER);
    iconsManager()->setIcon(ui->btnRemoveCustomTheme, IconsManager::ACTION_MISC_REMOVE);
    iconsManager()->setIcon(ui->btnReload, IconsManager::ACTION_MISC_RESET);
}

void EnvironmentAppearanceWidget::init()
{
    ThemeManager themeManager;
    QList<PAppTheme> appThemes = themeManager.getThemes();
    mThemesByName.clear();
    foreach(const PAppTheme& appTheme, appThemes) {
        mThemesByName.insert(appTheme->name(), appTheme);
        ui->cbTheme->addItem(makeThemeSwatchIcon(appTheme), appTheme->displayName(), appTheme->name());
    }
    ui->cbLanguage->addItem(tr("English"),"en");
    ui->cbLanguage->addItem(tr("Italian"),"it_IT");
    ui->cbLanguage->addItem(tr("Portuguese"),"pt_BR");
    ui->cbLanguage->addItem(tr("Simplified Chinese"),"zh_CN");
    ui->cbLanguage->addItem(tr("Traditional Chinese"),"zh_TW");
    ui->cbLanguage->addItem(tr("Russian"),"ru_RU");
    QList<PIconSet> iconSets = iconsManager()->listIconSets();
    foreach(const PIconSet& iconSet, iconSets) {
        ui->cbIconSet->addItem(iconSet->displayName,iconSet->name);
    }
    SettingsWidget::init();
    updateThemePreview(ui->cbTheme->currentData().toString());
}

void EnvironmentAppearanceWidget::on_cbTheme_currentIndexChanged(int /* index */)
{
    const QString key = ui->cbTheme->currentData().toString();
    PAppTheme appTheme = mThemesByName.value(key);
    if (!appTheme) {
        ThemeManager themeManager;
        appTheme = themeManager.theme(key);
    }
    if (!appTheme)
        return;
    ui->btnCustomize->setVisible(appTheme->category() == AppTheme::ThemeCategory::BuiltIn);
    ui->btnOpenCustomThemeFolder->setVisible(appTheme->category() == AppTheme::ThemeCategory::Custom);
    ui->btnRemoveCustomTheme->setVisible(appTheme->category() == AppTheme::ThemeCategory::Custom);
    ui->btnReload->setVisible(appTheme->category() == AppTheme::ThemeCategory::Custom
                              && key == pSettings->environment().theme());
    if(!appTheme->defaultIconSet().isEmpty()) {
        for (int i=0; i<ui->cbIconSet->count();i++) {
            if (ui->cbIconSet->itemData(i) == appTheme->defaultIconSet()) {
                ui->cbIconSet->setCurrentIndex(i);
                break;
            }
        }
    }
    updateThemePreview(key);
}


void EnvironmentAppearanceWidget::on_btnCustomize_clicked()
{
    ThemeManager themeManager;
    PAppTheme appTheme = themeManager.theme(ui->cbTheme->currentData().toString());
    QString customThemeFolder = pSettings->dirs().config(DirSettings::DataType::Theme);
    QDir dir{customThemeFolder};
    if (!dir.exists()) {
        dir.mkpath(customThemeFolder);
    }
    appTheme->copyTo(customThemeFolder);
    refreshThemeList(appTheme->name());
}


void EnvironmentAppearanceWidget::on_btnOpenCustomThemeFolder_clicked()
{
    QString customThemeFolder = pSettings->dirs().config(DirSettings::DataType::Theme);
    openFileFolderInExplorer(customThemeFolder);
}

void EnvironmentAppearanceWidget::refreshThemeList(const QString &currentThemeName)
{
    ThemeManager themeManager;
    ui->cbTheme->clear();
    mThemesByName.clear();
    QList<PAppTheme> appThemes = themeManager.getThemes();
    for (int i=0; i<appThemes.count();i++) {
        const PAppTheme& appTheme =appThemes[i];
        mThemesByName.insert(appTheme->name(), appTheme);
        ui->cbTheme->addItem(makeThemeSwatchIcon(appTheme), appTheme->displayName(), appTheme->name());
        if (appTheme->name() == currentThemeName)
            ui->cbTheme->setCurrentIndex(i);
    }
    updateThemePreview(ui->cbTheme->currentData().toString());
}


void EnvironmentAppearanceWidget::on_btnRemoveCustomTheme_clicked()
{
    ThemeManager themeManager;
    PAppTheme appTheme = themeManager.theme(ui->cbTheme->currentData().toString());
    if (appTheme->category() != AppTheme::ThemeCategory::Custom)
        return;
    QFile::remove(appTheme->filename());
    refreshThemeList(appTheme->name());
}


void EnvironmentAppearanceWidget::on_btnReload_clicked()
{
    if (ui->cbTheme->currentData().toString() != pSettings->environment().theme())
        return;
    pMainWindow->applySettings();
}
