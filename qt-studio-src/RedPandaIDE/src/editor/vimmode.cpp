/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * M4++ Lightweight Native Vim Mode Engine
 */
#include "vimmode.h"
#include "editor.h"
#include "../settings/editorsettings.h"

#include <QApplication>
#include <QClipboard>
#include <algorithm>

using QSynedit::CharPos;
using QSynedit::EditCaretType;
using QSynedit::EditCommand;

QString VimModeHandler::sYankText;
bool VimModeHandler::sYankLinewise = false;
QString VimModeHandler::sLastSearch;
bool VimModeHandler::sLastSearchForward = true;
VimModeHandler::CharMotionKind VimModeHandler::sLastFindKind = VimModeHandler::CharMotionKind::None;
QChar VimModeHandler::sLastFindChar;

namespace {

inline int charClass(QChar c, bool bigWord)
{
    if (c.isSpace())
        return 0;
    if (bigWord)
        return 1;
    if (c.isLetterOrNumber() || c == QLatin1Char('_'))
        return 1;
    return 2;
}

inline QString leadingWhitespace(const QString &line)
{
    int i = 0;
    while (i < line.length() && (line[i] == QLatin1Char(' ') || line[i] == QLatin1Char('\t')))
        ++i;
    return line.left(i);
}

inline QChar opToChar(int opVal)
{
    switch (opVal) {
    case 1: return QLatin1Char('d');
    case 2: return QLatin1Char('c');
    case 3: return QLatin1Char('y');
    case 4: return QLatin1Char('>');
    case 5: return QLatin1Char('<');
    default: return QChar();
    }
}

} // namespace

VimModeHandler::VimModeHandler(Editor *editor)
    : mEditor(editor)
{
}

void VimModeHandler::setEnabled(bool enabled)
{
    if (mEnabled == enabled)
        return;
    mEnabled = enabled;
    clearPending();
    mCmdPrefix = QChar();
    mCmdBuffer.clear();
    mTransientMessage.clear();

    if (mEnabled) {
        mMode = VimSubMode::Normal;
        if (mEditor) {
            mEditor->clearSelection();
            mEditor->setCaretPos(clampNormalPos(mEditor->caretPos()));
        }
    } else {
        mMode = VimSubMode::Insert;
        if (mEditor) {
            mEditor->setInsertMode(true);
        }
    }
    syncCaretShape();
    notifyStateChanged();
}

QString VimModeHandler::modeShortName() const
{
    if (!mEnabled)
        return QStringLiteral("OFF");
    switch (mMode) {
    case VimSubMode::Normal:      return QStringLiteral("NORMAL");
    case VimSubMode::Insert:      return QStringLiteral("INSERT");
    case VimSubMode::Visual:      return QStringLiteral("VISUAL");
    case VimSubMode::VisualLine:  return QStringLiteral("V-LINE");
    case VimSubMode::Replace:     return QStringLiteral("REPLACE");
    case VimSubMode::CommandLine: return QStringLiteral("COMMAND");
    }
    return QStringLiteral("NORMAL");
}

QString VimModeHandler::statusBadgeText() const
{
    if (!mEnabled)
        return QStringLiteral("VIM: OFF");
    QString text = QStringLiteral("VIM · ") + modeShortName();
    QString pend = pendingKeysText();
    if (!pend.isEmpty())
        text += QStringLiteral("  ") + pend;
    return text;
}

QString VimModeHandler::commandLineText() const
{
    if (!mEnabled)
        return QString();
    if (mMode == VimSubMode::CommandLine && !mCmdPrefix.isNull())
        return QString(mCmdPrefix) + mCmdBuffer + QStringLiteral("▌");
    return mTransientMessage;
}

QString VimModeHandler::pendingKeysText() const
{
    if (!mEnabled || mMode == VimSubMode::Insert || mMode == VimSubMode::CommandLine)
        return QString();
    QString s = mCountBuf;
    QChar opCh = opToChar(static_cast<int>(mPendingOp));
    if (!opCh.isNull())
        s += opCh;
    if (!mPendingPrefix.isNull())
        s += mPendingPrefix;
    if (mWaitingReplaceChar)
        s += QLatin1Char('r');
    switch (mPendingFind) {
    case CharMotionKind::FindForward:  s += QLatin1Char('f'); break;
    case CharMotionKind::FindBackward: s += QLatin1Char('F'); break;
    case CharMotionKind::TillForward:  s += QLatin1Char('t'); break;
    case CharMotionKind::TillBackward: s += QLatin1Char('T'); break;
    case CharMotionKind::None: break;
    }
    return s;
}

void VimModeHandler::syncCaretShape()
{
    if (!mEditor)
        return;

    if (!mEnabled) {
        mEditor->setInsertMode(true);
        if (mEditor->editorSettings()) {
            mEditor->setInsertCaret(mEditor->editorSettings()->caretForInsert());
            mEditor->setOverwriteCaret(mEditor->editorSettings()->caretForOverwrite());
        } else {
            mEditor->setInsertCaret(EditCaretType::VerticalLine);
            mEditor->setOverwriteCaret(EditCaretType::Block);
        }
        return;
    }

    switch (mMode) {
    case VimSubMode::Normal:
    case VimSubMode::Visual:
    case VimSubMode::VisualLine:
    case VimSubMode::CommandLine:
        mEditor->setInsertMode(true);
        mEditor->setInsertCaret(EditCaretType::Block);
        break;
    case VimSubMode::Insert:
        mEditor->setInsertMode(true);
        if (mEditor->editorSettings())
            mEditor->setInsertCaret(mEditor->editorSettings()->caretForInsert());
        else
            mEditor->setInsertCaret(EditCaretType::VerticalLine);
        break;
    case VimSubMode::Replace:
        mEditor->setInsertMode(false);
        mEditor->setOverwriteCaret(EditCaretType::HorizontalLine);
        break;
    }
}

void VimModeHandler::resetToNormal(bool stepLeft)
{
    if (!mEnabled)
        return;
    clearPending();
    mCmdPrefix = QChar();
    mCmdBuffer.clear();
    mTransientMessage.clear();

    if (mEditor) {
        mEditor->clearSelection();
        CharPos pos = mEditor->caretPos();
        if (stepLeft && pos.ch > 0)
            pos.ch -= 1;
        mEditor->setCaretPos(clampNormalPos(pos));
    }
    setMode(VimSubMode::Normal);
}

void VimModeHandler::setMode(VimSubMode mode)
{
    mMode = mode;
    syncCaretShape();
    notifyStateChanged();
}

void VimModeHandler::clearPending()
{
    mCountBuf.clear();
    mPendingOp = PendingOp::None;
    mPendingPrefix = QChar();
    mPendingFind = CharMotionKind::None;
    mWaitingReplaceChar = false;
}

void VimModeHandler::notifyStateChanged()
{
    if (mOnStateChanged)
        mOnStateChanged();
}

void VimModeHandler::setTransientMessage(const QString &msg)
{
    mTransientMessage = msg;
    notifyStateChanged();
}

bool VimModeHandler::wantsShortcutOverride(QKeyEvent *event) const
{
    if (!mEnabled || !event)
        return false;

    const Qt::KeyboardModifiers mods = event->modifiers() & (Qt::ControlModifier | Qt::AltModifier | Qt::MetaModifier);
    const int key = event->key();

    // Let Ctrl+Alt+V (global toggle) and Alt/Meta shortcuts pass through
    if (mods & (Qt::AltModifier | Qt::MetaModifier))
        return false;

    // Ctrl+[ acts as Escape in all Vim modes
    if (mods == Qt::ControlModifier && key == Qt::Key_BracketLeft)
        return true;

    if (mMode == VimSubMode::CommandLine)
        return (mods == Qt::NoModifier || key == Qt::Key_Escape);

    if (mMode == VimSubMode::Normal || mMode == VimSubMode::Visual || mMode == VimSubMode::VisualLine) {
        if (mods == Qt::ControlModifier) {
            // Claim Vim navigation & redo Ctrl bindings instead of IDE Replace/Duplicate
            if (key == Qt::Key_R || key == Qt::Key_D || key == Qt::Key_U || key == Qt::Key_B)
                return true;
        }
    }
    return false;
}

bool VimModeHandler::handleKeyPress(QKeyEvent *event)
{
    if (!mEnabled || !mEditor || !event)
        return false;

    const int key = event->key();
    const Qt::KeyboardModifiers mods = event->modifiers();

    // Ignore pure modifier presses
    if (key == Qt::Key_Shift || key == Qt::Key_Control || key == Qt::Key_Alt
        || key == Qt::Key_Meta || key == Qt::Key_CapsLock)
        return false;

    // Never hijack Alt/Meta shortcuts or Function keys (F1..F12)
    if ((mods & (Qt::AltModifier | Qt::MetaModifier)) || (key >= Qt::Key_F1 && key <= Qt::Key_F35))
        return false;

    switch (mMode) {
    case VimSubMode::Insert:
        return handleInsertKey(event);
    case VimSubMode::Replace:
        return handleReplaceKey(event);
    case VimSubMode::CommandLine:
        return handleCommandLineKey(event);
    case VimSubMode::Normal:
    case VimSubMode::Visual:
    case VimSubMode::VisualLine:
        return handleNormalOrVisualKey(event);
    }
    return false;
}

bool VimModeHandler::handleInsertKey(QKeyEvent *event)
{
    const int key = event->key();
    const Qt::KeyboardModifiers mods = event->modifiers();
    if (key == Qt::Key_Escape || ((mods & Qt::ControlModifier) && key == Qt::Key_BracketLeft)) {
        // If a completion popup is open, let Escape dismiss popup first or also exit cleanly
        if (mEditor->completionPopupVisible() || mEditor->headerCompletionPopupVisible())
            mEditor->cancelHint();
        resetToNormal(true);
        return true;
    }
    // Let Editor & QSynEdit handle everything else normally in Insert mode
    return false;
}

bool VimModeHandler::handleReplaceKey(QKeyEvent *event)
{
    const int key = event->key();
    const Qt::KeyboardModifiers mods = event->modifiers();
    if (key == Qt::Key_Escape || ((mods & Qt::ControlModifier) && key == Qt::Key_BracketLeft)) {
        resetToNormal(true);
        return true;
    }
    // Let QSynEdit overwrite characters normally while in Replace mode
    return false;
}

bool VimModeHandler::handleCommandLineKey(QKeyEvent *event)
{
    const int key = event->key();
    const Qt::KeyboardModifiers mods = event->modifiers();

    if (key == Qt::Key_Escape || ((mods & Qt::ControlModifier) && key == Qt::Key_BracketLeft)) {
        mCmdPrefix = QChar();
        mCmdBuffer.clear();
        mTransientMessage.clear();
        setMode(VimSubMode::Normal);
        return true;
    }
    if (key == Qt::Key_Return || key == Qt::Key_Enter) {
        const QChar prefix = mCmdPrefix;
        const QString buf = mCmdBuffer;
        mCmdPrefix = QChar();
        mCmdBuffer.clear();
        setMode(VimSubMode::Normal);
        if (prefix == QLatin1Char(':')) {
            executeExCommand(buf);
        } else if (prefix == QLatin1Char('/')) {
            if (!buf.isEmpty()) {
                sLastSearch = buf;
                sLastSearchForward = true;
            }
            executeSearch(sLastSearch, true, false);
        } else if (prefix == QLatin1Char('?')) {
            if (!buf.isEmpty()) {
                sLastSearch = buf;
                sLastSearchForward = false;
            }
            executeSearch(sLastSearch, false, false);
        }
        return true;
    }
    if (key == Qt::Key_Backspace) {
        if (mCmdBuffer.isEmpty()) {
            mCmdPrefix = QChar();
            setMode(VimSubMode::Normal);
        } else {
            mCmdBuffer.chop(1);
            notifyStateChanged();
        }
        return true;
    }

    const QString text = event->text();
    if (!text.isEmpty() && text[0].isPrint() && !(mods & Qt::ControlModifier)) {
        mCmdBuffer += text;
        notifyStateChanged();
        return true;
    }
    return true;
}

int VimModeHandler::consumeCount(int fallback)
{
    if (mCountBuf.isEmpty())
        return fallback;
    bool ok = false;
    int v = mCountBuf.toInt(&ok);
    mCountBuf.clear();
    if (!ok || v <= 0)
        return fallback;
    return std::min(v, 10000);
}

int VimModeHandler::lineLastCharCol(int line) const
{
    if (!mEditor || line < 0 || line >= mEditor->lineCount())
        return 0;
    const int len = mEditor->lineText(line).length();
    return len > 0 ? len - 1 : 0;
}

int VimModeHandler::firstNonBlankCol(int line) const
{
    if (!mEditor || line < 0 || line >= mEditor->lineCount())
        return 0;
    const QString s = mEditor->lineText(line);
    int i = 0;
    while (i < s.length() && s[i].isSpace())
        ++i;
    return (i < s.length()) ? i : lineLastCharCol(line);
}

CharPos VimModeHandler::clampNormalPos(CharPos pos) const
{
    if (!mEditor || mEditor->lineCount() <= 0)
        return CharPos{0, 0};
    pos.line = std::clamp(pos.line, 0, mEditor->lineCount() - 1);
    const int maxCh = lineLastCharCol(pos.line);
    pos.ch = std::clamp(pos.ch, 0, maxCh);
    return pos;
}

CharPos VimModeHandler::moveWordForward(CharPos pos, bool bigWord, int count) const
{
    const int totalLines = mEditor->lineCount();
    if (totalLines <= 0)
        return CharPos{0, 0};

    for (int step = 0; step < count; ++step) {
        QString line = mEditor->lineText(pos.line);
        int len = line.length();
        if (pos.ch < len) {
            int cls = charClass(line[pos.ch], bigWord);
            if (cls != 0) {
                while (pos.ch < len && charClass(line[pos.ch], bigWord) == cls)
                    ++pos.ch;
            }
            while (pos.ch < len && line[pos.ch].isSpace())
                ++pos.ch;
        }
        while (pos.ch >= len && pos.line + 1 < totalLines) {
            ++pos.line;
            pos.ch = 0;
            line = mEditor->lineText(pos.line);
            len = line.length();
            while (pos.ch < len && line[pos.ch].isSpace())
                ++pos.ch;
            if (len == 0)
                break; // Vim stops on empty lines
        }
        if (pos.ch >= len && pos.line == totalLines - 1) {
            pos.ch = lineLastCharCol(pos.line);
            break;
        }
    }
    return pos;
}

CharPos VimModeHandler::moveWordEnd(CharPos pos, bool bigWord, int count) const
{
    const int totalLines = mEditor->lineCount();
    if (totalLines <= 0)
        return CharPos{0, 0};

    for (int step = 0; step < count; ++step) {
        QString line = mEditor->lineText(pos.line);
        int len = line.length();
        ++pos.ch;
        while (true) {
            while (pos.ch < len && line[pos.ch].isSpace())
                ++pos.ch;
            if (pos.ch < len)
                break;
            if (pos.line + 1 >= totalLines) {
                pos.ch = lineLastCharCol(pos.line);
                return pos;
            }
            ++pos.line;
            pos.ch = 0;
            line = mEditor->lineText(pos.line);
            len = line.length();
        }
        int cls = charClass(line[pos.ch], bigWord);
        while (pos.ch + 1 < len && charClass(line[pos.ch + 1], bigWord) == cls)
            ++pos.ch;
    }
    return pos;
}

CharPos VimModeHandler::moveWordBackward(CharPos pos, bool bigWord, int count) const
{
    if (mEditor->lineCount() <= 0)
        return CharPos{0, 0};

    for (int step = 0; step < count; ++step) {
        if (pos.ch > 0) {
            --pos.ch;
        } else if (pos.line > 0) {
            --pos.line;
            pos.ch = lineLastCharCol(pos.line);
        } else {
            return CharPos{0, 0};
        }

        QString line = mEditor->lineText(pos.line);
        while (true) {
            if (!line.isEmpty()) {
                pos.ch = std::min(pos.ch, static_cast<int>(line.length()) - 1);
                while (pos.ch >= 0 && line[pos.ch].isSpace())
                    --pos.ch;
                if (pos.ch >= 0)
                    break;
            }
            if (pos.line == 0) {
                return CharPos{0, 0};
            }
            --pos.line;
            line = mEditor->lineText(pos.line);
            if (line.isEmpty()) {
                pos.ch = 0;
                break;
            }
            pos.ch = line.length() - 1;
        }

        if (!line.isEmpty() && pos.ch >= 0) {
            int cls = charClass(line[pos.ch], bigWord);
            while (pos.ch > 0 && charClass(line[pos.ch - 1], bigWord) == cls)
                --pos.ch;
        }
    }
    return pos;
}

CharPos VimModeHandler::moveParagraph(CharPos pos, bool forward, int count) const
{
    const int total = mEditor->lineCount();
    if (total <= 0)
        return CharPos{0, 0};

    int line = pos.line;
    for (int step = 0; step < count; ++step) {
        if (forward) {
            while (line + 1 < total && mEditor->lineText(line).trimmed().isEmpty())
                ++line;
            while (line + 1 < total && !mEditor->lineText(line).trimmed().isEmpty())
                ++line;
        } else {
            while (line > 0 && mEditor->lineText(line).trimmed().isEmpty())
                --line;
            while (line > 0 && !mEditor->lineText(line).trimmed().isEmpty())
                --line;
        }
    }
    return CharPos{0, line};
}

VimModeHandler::MotionResult VimModeHandler::computeSimpleMotion(QChar key, int count) const
{
    MotionResult res;
    if (!mEditor || mEditor->lineCount() <= 0)
        return res;

    const CharPos cur = mEditor->caretPos();
    const int total = mEditor->lineCount();

    switch (key.unicode()) {
    case 'h':
        res.valid = true;
        res.target = CharPos{std::max(0, cur.ch - count), cur.line};
        return res;
    case 'l':
        res.valid = true;
        res.target = CharPos{std::min(lineLastCharCol(cur.line), cur.ch + count), cur.line};
        return res;
    case 'j': {
        res.valid = true;
        res.linewise = true;
        int nl = std::min(total - 1, cur.line + count);
        res.target = CharPos{std::min(cur.ch, lineLastCharCol(nl)), nl};
        return res;
    }
    case 'k': {
        res.valid = true;
        res.linewise = true;
        int nl = std::max(0, cur.line - count);
        res.target = CharPos{std::min(cur.ch, lineLastCharCol(nl)), nl};
        return res;
    }
    case '0':
        res.valid = true;
        res.target = CharPos{0, cur.line};
        return res;
    case '^':
    case '_':
        res.valid = true;
        res.target = CharPos{firstNonBlankCol(cur.line), cur.line};
        return res;
    case '$': {
        res.valid = true;
        res.inclusive = true;
        int nl = std::min(total - 1, cur.line + std::max(0, count - 1));
        res.target = CharPos{lineLastCharCol(nl), nl};
        return res;
    }
    case 'w':
        res.valid = true;
        res.target = moveWordForward(cur, false, count);
        return res;
    case 'W':
        res.valid = true;
        res.target = moveWordForward(cur, true, count);
        return res;
    case 'e':
        res.valid = true;
        res.inclusive = true;
        res.target = moveWordEnd(cur, false, count);
        return res;
    case 'E':
        res.valid = true;
        res.inclusive = true;
        res.target = moveWordEnd(cur, true, count);
        return res;
    case 'b':
        res.valid = true;
        res.target = moveWordBackward(cur, false, count);
        return res;
    case 'B':
        res.valid = true;
        res.target = moveWordBackward(cur, true, count);
        return res;
    case '{':
        res.valid = true;
        res.linewise = true;
        res.target = moveParagraph(cur, false, count);
        return res;
    case '}':
        res.valid = true;
        res.linewise = true;
        res.target = moveParagraph(cur, true, count);
        return res;
    case '%': {
        CharPos match = mEditor->getMatchingBracket(cur);
        if (match.line >= 0 && match.ch >= 0 && match != cur) {
            res.valid = true;
            res.inclusive = true;
            res.target = clampNormalPos(match);
        }
        return res;
    }
    case 'G': {
        res.valid = true;
        res.linewise = true;
        int nl = (count > 0 && !mCountBuf.isEmpty()) ? std::clamp(count - 1, 0, total - 1) : (total - 1);
        res.target = CharPos{firstNonBlankCol(nl), nl};
        return res;
    }
    case 'H': {
        res.valid = true;
        res.linewise = true;
        int nl = std::clamp(mEditor->topLine() + std::max(0, count - 1), 0, total - 1);
        res.target = CharPos{firstNonBlankCol(nl), nl};
        return res;
    }
    case 'M': {
        res.valid = true;
        res.linewise = true;
        int vis = std::max(1, mEditor->linesInWindow());
        int nl = std::clamp(mEditor->topLine() + vis / 2, 0, total - 1);
        res.target = CharPos{firstNonBlankCol(nl), nl};
        return res;
    }
    case 'L': {
        res.valid = true;
        res.linewise = true;
        int vis = std::max(1, mEditor->linesInWindow());
        int nl = std::clamp(mEditor->topLine() + vis - count, 0, total - 1);
        res.target = CharPos{firstNonBlankCol(nl), nl};
        return res;
    }
    default:
        return res;
    }
}

VimModeHandler::MotionResult VimModeHandler::computeCharFindMotion(CharMotionKind kind, QChar targetCh, int count) const
{
    MotionResult res;
    if (!mEditor || mEditor->lineCount() <= 0 || targetCh.isNull())
        return res;

    const CharPos cur = mEditor->caretPos();
    const QString line = mEditor->lineText(cur.line);
    if (line.isEmpty())
        return res;

    const bool forward = (kind == CharMotionKind::FindForward || kind == CharMotionKind::TillForward);
    const bool till = (kind == CharMotionKind::TillForward || kind == CharMotionKind::TillBackward);

    int pos = cur.ch;
    int found = -1;
    for (int step = 0; step < count; ++step) {
        if (forward) {
            int searchStart = (step == 0 && till && pos + 1 < line.length() && line[pos + 1] == targetCh)
                                  ? pos + 2
                                  : pos + 1;
            int idx = line.indexOf(targetCh, searchStart);
            if (idx < 0)
                return res;
            found = idx;
            pos = idx;
        } else {
            int searchStart = (step == 0 && till && pos - 1 >= 0 && line[pos - 1] == targetCh)
                                  ? pos - 2
                                  : pos - 1;
            if (searchStart < 0)
                return res;
            int idx = line.lastIndexOf(targetCh, searchStart);
            if (idx < 0)
                return res;
            found = idx;
            pos = idx;
        }
    }

    if (found < 0)
        return res;

    res.valid = true;
    res.inclusive = forward;
    int destCh = found;
    if (till)
        destCh = forward ? std::max(cur.ch, found - 1) : std::min(cur.ch, found + 1);
    res.target = CharPos{destCh, cur.line};
    return res;
}

VimModeHandler::MotionResult VimModeHandler::computeGPrefixMotion(QChar secondKey, int count) const
{
    MotionResult res;
    const int total = mEditor->lineCount();
    if (total <= 0)
        return res;

    if (secondKey == QLatin1Char('g')) {
        res.valid = true;
        res.linewise = true;
        int nl = std::clamp(count - 1, 0, total - 1);
        res.target = CharPos{firstNonBlankCol(nl), nl};
    } else if (secondKey == QLatin1Char('e')) {
        res.valid = true;
        res.inclusive = true;
        CharPos p = moveWordBackward(mEditor->caretPos(), false, count);
        res.target = moveWordEnd(p, false, 1);
    }
    return res;
}

VimModeHandler::RangeResult VimModeHandler::computeTextObject(bool inner, QChar objChar) const
{
    RangeResult out;
    if (!mEditor || mEditor->lineCount() <= 0)
        return out;

    const CharPos cur = mEditor->caretPos();
    const QString line = mEditor->lineText(cur.line);

    // Word text object: iw / aw / iW / aW
    if (objChar == QLatin1Char('w') || objChar == QLatin1Char('W')) {
        if (line.isEmpty())
            return out;
        const bool bigWord = (objChar == QLatin1Char('W'));
        int ch = std::clamp(cur.ch, 0, static_cast<int>(line.length()) - 1);
        int cls = charClass(line[ch], bigWord);
        int start = ch;
        int end = ch + 1;
        while (start > 0 && charClass(line[start - 1], bigWord) == cls)
            --start;
        while (end < line.length() && charClass(line[end], bigWord) == cls)
            ++end;
        if (!inner) {
            if (end < line.length() && line[end].isSpace()) {
                while (end < line.length() && line[end].isSpace())
                    ++end;
            } else if (start > 0 && line[start - 1].isSpace()) {
                while (start > 0 && line[start - 1].isSpace())
                    --start;
            }
        }
        out.valid = true;
        out.start = CharPos{start, cur.line};
        out.end = CharPos{end, cur.line};
        return out;
    }

    // Quote text objects on current line: " ' `
    if (objChar == QLatin1Char('"') || objChar == QLatin1Char('\'') || objChar == QLatin1Char('`')) {
        int left = -1;
        int right = -1;
        int countBefore = 0;
        for (int i = 0; i <= std::min(cur.ch, static_cast<int>(line.length()) - 1); ++i) {
            if (line[i] == objChar && (i == 0 || line[i - 1] != QLatin1Char('\\'))) {
                ++countBefore;
                if (countBefore % 2 == 1)
                    left = i;
                else if (i == cur.ch) {
                    right = i;
                    break;
                }
            }
        }
        if (left >= 0 && right < 0) {
            for (int i = left + 1; i < line.length(); ++i) {
                if (line[i] == objChar && line[i - 1] != QLatin1Char('\\')) {
                    right = i;
                    break;
                }
            }
        }
        if (left < 0 || right < 0) {
            // Try first quote pair after cursor on the same line
            left = line.indexOf(objChar, cur.ch);
            if (left >= 0)
                right = line.indexOf(objChar, left + 1);
        }
        if (left >= 0 && right > left) {
            out.valid = true;
            out.start = CharPos{inner ? left + 1 : left, cur.line};
            out.end = CharPos{inner ? right : right + 1, cur.line};
        }
        return out;
    }

    // Paired delimiter text objects across lines: (), [], {}, <>
    QChar openCh, closeCh;
    switch (objChar.unicode()) {
    case '(': case ')': case 'b': openCh = QLatin1Char('('); closeCh = QLatin1Char(')'); break;
    case '[': case ']':           openCh = QLatin1Char('['); closeCh = QLatin1Char(']'); break;
    case '{': case '}': case 'B': openCh = QLatin1Char('{'); closeCh = QLatin1Char('}'); break;
    case '<': case '>':           openCh = QLatin1Char('<'); closeCh = QLatin1Char('>'); break;
    default: return out;
    }

    // Scan backward for enclosing openCh, then forward for matching closeCh
    const int total = mEditor->lineCount();
    CharPos openPos{-1, -1};
    int depth = 0;
    for (int l = cur.line; l >= 0 && openPos.line < 0; --l) {
        const QString s = mEditor->lineText(l);
        int startCol = (l == cur.line) ? std::min(cur.ch, static_cast<int>(s.length()) - 1) : static_cast<int>(s.length()) - 1;
        for (int c = startCol; c >= 0; --c) {
            if (s[c] == closeCh && !(l == cur.line && c == cur.ch))
                ++depth;
            else if (s[c] == openCh) {
                if (depth == 0) {
                    openPos = CharPos{c, l};
                    break;
                }
                --depth;
            }
        }
    }
    if (openPos.line < 0)
        return out;

    CharPos closePos{-1, -1};
    depth = 0;
    for (int l = openPos.line; l < total && closePos.line < 0; ++l) {
        const QString s = mEditor->lineText(l);
        int startCol = (l == openPos.line) ? openPos.ch + 1 : 0;
        for (int c = startCol; c < s.length(); ++c) {
            if (s[c] == openCh)
                ++depth;
            else if (s[c] == closeCh) {
                if (depth == 0) {
                    closePos = CharPos{c, l};
                    break;
                }
                --depth;
            }
        }
    }
    if (closePos.line < 0)
        return out;

    out.valid = true;
    if (inner) {
        out.start = CharPos{openPos.ch + 1, openPos.line};
        out.end = closePos;
    } else {
        out.start = openPos;
        out.end = CharPos{closePos.ch + 1, closePos.line};
    }
    return out;
}

void VimModeHandler::updateVisualSelection()
{
    if (!mEditor)
        return;

    const CharPos cur = clampNormalPos(mEditor->caretPos());
    if (mMode == VimSubMode::VisualLine) {
        int startLine = std::min(mVisualAnchor.line, cur.line);
        int endLine = std::max(mVisualAnchor.line, cur.line);
        CharPos selStart{0, startLine};
        CharPos selEnd{mEditor->lineText(endLine).length(), endLine};
        mEditor->setCaretAndSelection(cur, selStart, selEnd);
    } else if (mMode == VimSubMode::Visual) {
        CharPos a = mVisualAnchor;
        CharPos b = cur;
        if (b < a)
            std::swap(a, b);
        const int endLineLen = mEditor->lineText(b.line).length();
        CharPos selEnd{std::min(endLineLen, b.ch + 1), b.line};
        mEditor->setCaretAndSelection(cur, a, selEnd);
    }
}

void VimModeHandler::storeYank(const QString &text, bool linewise)
{
    sYankText = text;
    sYankLinewise = linewise;
    if (QClipboard *cb = QApplication::clipboard())
        cb->setText(text);
}

QString VimModeHandler::readYankText(bool &outLinewise)
{
    if (QClipboard *cb = QApplication::clipboard()) {
        const QString clip = cb->text();
        if (!clip.isEmpty() && clip != sYankText) {
            outLinewise = false;
            return clip;
        }
    }
    outLinewise = sYankLinewise;
    return sYankText;
}

void VimModeHandler::yankLineRange(int firstLine, int lastLine)
{
    const int total = mEditor->lineCount();
    if (total <= 0)
        return;
    firstLine = std::clamp(firstLine, 0, total - 1);
    lastLine = std::clamp(lastLine, firstLine, total - 1);

    QStringList lines;
    lines.reserve(lastLine - firstLine + 1);
    for (int l = firstLine; l <= lastLine; ++l)
        lines.append(mEditor->lineText(l));
    storeYank(lines.join(QLatin1Char('\n')) + QLatin1Char('\n'), true);
    int n = lastLine - firstLine + 1;
    setTransientMessage(n == 1 ? QStringLiteral("1 line yanked")
                               : QStringLiteral("%1 lines yanked").arg(n));
}

void VimModeHandler::deleteLineRange(int firstLine, int lastLine, bool intoInsert)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;
    const int total = mEditor->lineCount();
    firstLine = std::clamp(firstLine, 0, total - 1);
    lastLine = std::clamp(lastLine, firstLine, total - 1);

    yankLineRange(firstLine, lastLine);

    if (intoInsert) {
        // cc / S: replace lines with single indented empty line and enter Insert mode
        const QString indent = leadingWhitespace(mEditor->lineText(firstLine));
        mEditor->beginEditing();
        mEditor->setSelBeginEnd(CharPos{0, firstLine}, CharPos{mEditor->lineText(lastLine).length(), lastLine});
        mEditor->setSelText(indent);
        mEditor->setCaretPos(CharPos{indent.length(), firstLine});
        mEditor->endEditing();
        setMode(VimSubMode::Insert);
        return;
    }

    mEditor->beginEditing();
    if (firstLine == 0 && lastLine == total - 1) {
        mEditor->setSelBeginEnd(CharPos{0, 0}, CharPos{mEditor->lineText(lastLine).length(), lastLine});
        mEditor->setSelText(QString());
        mEditor->setCaretPos(CharPos{0, 0});
    } else if (lastLine < total - 1) {
        mEditor->setSelBeginEnd(CharPos{0, firstLine}, CharPos{0, lastLine + 1});
        mEditor->setSelText(QString());
        mEditor->setCaretPos(CharPos{firstNonBlankCol(firstLine), firstLine});
    } else {
        // Deleting through the final line: remove newline of previous line too
        int prevLine = firstLine - 1;
        mEditor->setSelBeginEnd(CharPos{mEditor->lineText(prevLine).length(), prevLine},
                                CharPos{mEditor->lineText(lastLine).length(), lastLine});
        mEditor->setSelText(QString());
        mEditor->setCaretPos(CharPos{firstNonBlankCol(prevLine), prevLine});
    }
    mEditor->endEditing();
    mEditor->clearSelection();
    mEditor->setCaretPos(clampNormalPos(mEditor->caretPos()));
}

void VimModeHandler::indentLineRange(int firstLine, int lastLine, bool indent)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;
    const int total = mEditor->lineCount();
    firstLine = std::clamp(firstLine, 0, total - 1);
    lastLine = std::clamp(lastLine, firstLine, total - 1);

    mEditor->beginEditing();
    mEditor->setSelBeginEnd(CharPos{0, firstLine}, CharPos{mEditor->lineText(lastLine).length(), lastLine});
    mEditor->processCommand(indent ? EditCommand::BlockIndent : EditCommand::BlockUnindent);
    mEditor->endEditing();
    mEditor->clearSelection();
    mEditor->setCaretPos(CharPos{firstNonBlankCol(firstLine), firstLine});
}

void VimModeHandler::applyOperatorRange(PendingOp op, const RangeResult &range)
{
    if (!range.valid || !mEditor)
        return;

    if (range.linewise) {
        int l1 = std::min(range.start.line, range.end.line);
        int l2 = std::max(range.start.line, range.end.line);
        switch (op) {
        case PendingOp::Delete:   deleteLineRange(l1, l2, false); break;
        case PendingOp::Change:   deleteLineRange(l1, l2, true);  break;
        case PendingOp::Yank:     yankLineRange(l1, l2);          break;
        case PendingOp::Indent:   indentLineRange(l1, l2, true);  break;
        case PendingOp::Unindent: indentLineRange(l1, l2, false); break;
        case PendingOp::None:     break;
        }
        return;
    }

    CharPos s = range.start;
    CharPos e = range.end;
    if (e < s)
        std::swap(s, e);

    if (op == PendingOp::Indent || op == PendingOp::Unindent) {
        indentLineRange(s.line, e.line, op == PendingOp::Indent);
        return;
    }

    mEditor->setSelBeginEnd(s, e);
    const QString selected = mEditor->selText();

    if (op == PendingOp::Yank) {
        storeYank(selected, false);
        mEditor->clearSelection();
        mEditor->setCaretPos(clampNormalPos(s));
        setTransientMessage(QStringLiteral("Yanked %1 chars").arg(selected.length()));
        return;
    }

    if (mEditor->readOnly()) {
        mEditor->clearSelection();
        return;
    }

    storeYank(selected, false);
    mEditor->beginEditing();
    mEditor->setSelBeginEnd(s, e);
    mEditor->setSelText(QString());
    mEditor->endEditing();
    mEditor->clearSelection();

    if (op == PendingOp::Change) {
        mEditor->setCaretPos(s);
        setMode(VimSubMode::Insert);
    } else {
        mEditor->setCaretPos(clampNormalPos(s));
    }
}

void VimModeHandler::pasteRegister(bool after, int count)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;

    bool linewise = false;
    QString text = readYankText(linewise);
    if (text.isEmpty())
        return;

    if (linewise) {
        QString payload = text;
        if (payload.endsWith(QLatin1Char('\n')))
            payload.chop(1);
        QString repeated = payload;
        for (int i = 1; i < count; ++i)
            repeated += QLatin1Char('\n') + payload;

        const int curLine = mEditor->caretLine();
        mEditor->beginEditing();
        if (after) {
            int endCol = mEditor->lineText(curLine).length();
            mEditor->setSelBeginEnd(CharPos{endCol, curLine}, CharPos{endCol, curLine});
            mEditor->setSelText(QLatin1Char('\n') + repeated);
            mEditor->setCaretPos(CharPos{firstNonBlankCol(curLine + 1), curLine + 1});
        } else {
            mEditor->setSelBeginEnd(CharPos{0, curLine}, CharPos{0, curLine});
            mEditor->setSelText(repeated + QLatin1Char('\n'));
            mEditor->setCaretPos(CharPos{firstNonBlankCol(curLine), curLine});
        }
        mEditor->endEditing();
        mEditor->clearSelection();
        return;
    }

    QString repeated;
    repeated.reserve(text.length() * count);
    for (int i = 0; i < count; ++i)
        repeated += text;

    CharPos pos = mEditor->caretPos();
    const int lineLen = mEditor->lineText(pos.line).length();
    if (after && pos.ch < lineLen)
        pos.ch += 1;

    mEditor->beginEditing();
    mEditor->setSelBeginEnd(pos, pos);
    mEditor->setSelText(repeated);
    mEditor->endEditing();
    mEditor->clearSelection();

    CharPos afterPos = mEditor->caretPos();
    if (afterPos.ch > 0)
        afterPos.ch -= 1;
    mEditor->setCaretPos(clampNormalPos(afterPos));
}

void VimModeHandler::openNewLine(bool below)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;
    const int curLine = mEditor->caretLine();
    const QString indent = leadingWhitespace(mEditor->lineText(curLine));

    mEditor->beginEditing();
    if (below) {
        int endCol = mEditor->lineText(curLine).length();
        mEditor->setSelBeginEnd(CharPos{endCol, curLine}, CharPos{endCol, curLine});
        mEditor->setSelText(QLatin1Char('\n') + indent);
        mEditor->setCaretPos(CharPos{indent.length(), curLine + 1});
    } else {
        mEditor->setSelBeginEnd(CharPos{0, curLine}, CharPos{0, curLine});
        mEditor->setSelText(indent + QLatin1Char('\n'));
        mEditor->setCaretPos(CharPos{indent.length(), curLine});
    }
    mEditor->endEditing();
    setMode(VimSubMode::Insert);
}

void VimModeHandler::joinLines(int count)
{
    if (mEditor->readOnly())
        return;
    int joins = std::max(1, count);
    const int curLine = mEditor->caretLine();
    mEditor->beginEditing();
    for (int i = 0; i < joins; ++i) {
        if (curLine + 1 >= mEditor->lineCount())
            break;
        const QString curText = mEditor->lineText(curLine);
        const QString nextText = mEditor->lineText(curLine + 1);
        int lead = 0;
        while (lead < nextText.length() && nextText[lead].isSpace())
            ++lead;
        const bool needSpace = !curText.isEmpty() && !curText.endsWith(QLatin1Char(' '))
                               && lead < nextText.length();
        const int joinCol = curText.length();
        mEditor->setSelBeginEnd(CharPos{curText.length(), curLine}, CharPos{lead, curLine + 1});
        mEditor->setSelText(needSpace ? QStringLiteral(" ") : QString());
        mEditor->setCaretPos(CharPos{joinCol, curLine});
    }
    mEditor->endEditing();
    mEditor->clearSelection();
}

void VimModeHandler::toggleCaseUnderCursor(int count)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;
    CharPos pos = mEditor->caretPos();
    const QString line = mEditor->lineText(pos.line);
    if (line.isEmpty() || pos.ch >= line.length())
        return;
    int endCol = std::min(static_cast<int>(line.length()), pos.ch + count);
    QString out;
    out.reserve(endCol - pos.ch);
    for (int i = pos.ch; i < endCol; ++i) {
        QChar c = line[i];
        out += c.isUpper() ? c.toLower() : c.toUpper();
    }
    mEditor->beginEditing();
    mEditor->setSelBeginEnd(pos, CharPos{endCol, pos.line});
    mEditor->setSelText(out);
    mEditor->endEditing();
    mEditor->clearSelection();
    mEditor->setCaretPos(clampNormalPos(CharPos{endCol, pos.line}));
}

void VimModeHandler::transformVisualCase(int mode)
{
    if (mEditor->readOnly() || !mEditor->selAvail())
        return;
    CharPos s = mEditor->selBegin();
    CharPos e = mEditor->selEnd();
    QString text = mEditor->selText();
    for (int i = 0; i < text.length(); ++i) {
        QChar c = text[i];
        if (mode == 0)
            text[i] = c.isUpper() ? c.toLower() : c.toUpper();
        else if (mode == 1)
            text[i] = c.toLower();
        else
            text[i] = c.toUpper();
    }
    mEditor->beginEditing();
    mEditor->setSelBeginEnd(s, e);
    mEditor->setSelText(text);
    mEditor->endEditing();
    resetToNormal(false);
    mEditor->setCaretPos(clampNormalPos(s));
}

void VimModeHandler::deleteSingleChar(bool forward, int count)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;
    CharPos pos = mEditor->caretPos();
    const QString line = mEditor->lineText(pos.line);
    if (line.isEmpty())
        return;

    int startCol = forward ? pos.ch : std::max(0, pos.ch - count);
    int endCol = forward ? std::min(static_cast<int>(line.length()), pos.ch + count) : pos.ch;
    if (endCol <= startCol)
        return;

    RangeResult r;
    r.valid = true;
    r.start = CharPos{startCol, pos.line};
    r.end = CharPos{endCol, pos.line};
    applyOperatorRange(PendingOp::Delete, r);
}

void VimModeHandler::replaceCharUnderCursor(QChar ch, int count)
{
    if (mEditor->readOnly() || mEditor->lineCount() <= 0)
        return;
    CharPos pos = mEditor->caretPos();
    const QString line = mEditor->lineText(pos.line);
    if (pos.ch >= line.length())
        return;
    int actual = std::min(count, static_cast<int>(line.length()) - pos.ch);
    mEditor->beginEditing();
    mEditor->setSelBeginEnd(pos, CharPos{pos.ch + actual, pos.line});
    mEditor->setSelText(QString(actual, ch));
    mEditor->endEditing();
    mEditor->clearSelection();
    mEditor->setCaretPos(clampNormalPos(CharPos{pos.ch + actual - 1, pos.line}));
}

void VimModeHandler::executeSearch(const QString &pattern, bool forward, bool fromCurrentPos)
{
    if (pattern.isEmpty() || !mEditor || mEditor->lineCount() <= 0)
        return;

    const int total = mEditor->lineCount();
    const CharPos cur = mEditor->caretPos();

    if (forward) {
        int startLine = cur.line;
        int startCol = fromCurrentPos ? cur.ch : cur.ch + 1;
        for (int pass = 0; pass < 2; ++pass) {
            int lBegin = (pass == 0) ? startLine : 0;
            int lEnd = (pass == 0) ? total - 1 : startLine;
            for (int l = lBegin; l <= lEnd; ++l) {
                const QString text = mEditor->lineText(l);
                int col = (pass == 0 && l == startLine) ? startCol : 0;
                if (col < text.length()) {
                    int idx = text.indexOf(pattern, col, Qt::CaseSensitive);
                    if (idx >= 0) {
                        mEditor->setCaretPosCentered(CharPos{idx, l});
                        if (mMode == VimSubMode::Visual || mMode == VimSubMode::VisualLine)
                            updateVisualSelection();
                        setTransientMessage(pass == 1 ? QStringLiteral("Search wrapped: /%1").arg(pattern)
                                                      : QStringLiteral("/%1").arg(pattern));
                        return;
                    }
                }
            }
        }
    } else {
        int startLine = cur.line;
        int startCol = cur.ch - 1;
        for (int pass = 0; pass < 2; ++pass) {
            int lBegin = (pass == 0) ? startLine : total - 1;
            int lEnd = (pass == 0) ? 0 : startLine;
            for (int l = lBegin; l >= lEnd; --l) {
                const QString text = mEditor->lineText(l);
                int col = (pass == 0 && l == startLine) ? startCol : text.length() - 1;
                if (col >= 0 && !text.isEmpty()) {
                    int idx = text.lastIndexOf(pattern, col, Qt::CaseSensitive);
                    if (idx >= 0) {
                        mEditor->setCaretPosCentered(CharPos{idx, l});
                        if (mMode == VimSubMode::Visual || mMode == VimSubMode::VisualLine)
                            updateVisualSelection();
                        setTransientMessage(pass == 1 ? QStringLiteral("Search wrapped: ?%1").arg(pattern)
                                                      : QStringLiteral("?%1").arg(pattern));
                        return;
                    }
                }
            }
        }
    }
    setTransientMessage(QStringLiteral("Pattern not found: %1").arg(pattern));
}

void VimModeHandler::searchWordUnderCursor(bool forward)
{
    RangeResult word = computeTextObject(true, QLatin1Char('w'));
    if (!word.valid)
        return;
    const QString line = mEditor->lineText(word.start.line);
    const QString w = line.mid(word.start.ch, word.end.ch - word.start.ch).trimmed();
    if (w.isEmpty())
        return;
    sLastSearch = w;
    sLastSearchForward = forward;
    executeSearch(w, forward, false);
}

void VimModeHandler::executeExCommand(const QString &rawCmd)
{
    const QString cmd = rawCmd.trimmed();
    if (cmd.isEmpty())
        return;

    // :<number> -> jump to 1-based line number
    bool isNum = false;
    int lineNum = cmd.toInt(&isNum);
    if (isNum) {
        int target = std::clamp(lineNum - 1, 0, std::max(0, mEditor->lineCount() - 1));
        mEditor->setCaretPosCentered(CharPos{firstNonBlankCol(target), target});
        setTransientMessage(QStringLiteral("Line %1").arg(target + 1));
        return;
    }

    if (cmd == QLatin1String("noh") || cmd == QLatin1String("nohlsearch")) {
        mTransientMessage.clear();
        notifyStateChanged();
        return;
    }

    if (cmd == QLatin1String("w") || cmd == QLatin1String("write")
        || cmd == QLatin1String("wa") || cmd == QLatin1String("wall")
        || cmd == QLatin1String("q") || cmd == QLatin1String("quit")
        || cmd == QLatin1String("q!") || cmd == QLatin1String("wq")
        || cmd == QLatin1String("x") || cmd == QLatin1String("wqa")
        || cmd == QLatin1String("vim off") || cmd == QLatin1String("novim")) {
        if (mOnExCommand)
            mOnExCommand(cmd);
        return;
    }

    setTransientMessage(QStringLiteral("Unknown command: :%1").arg(cmd));
}

void VimModeHandler::centerCurrentLine()
{
    if (!mEditor)
        return;
    mEditor->setCaretPosCentered(mEditor->caretPos());
}

void VimModeHandler::scrollHalfPage(bool down, int count)
{
    if (!mEditor || mEditor->lineCount() <= 0)
        return;
    int half = std::max(1, mEditor->linesInWindow() / 2);
    int delta = half * std::max(1, count) * (down ? 1 : -1);
    int targetLine = std::clamp(mEditor->caretLine() + delta, 0, mEditor->lineCount() - 1);
    mEditor->setCaretPosCentered(CharPos{firstNonBlankCol(targetLine), targetLine});
    if (mMode == VimSubMode::Visual || mMode == VimSubMode::VisualLine)
        updateVisualSelection();
}

void VimModeHandler::scrollFullPage(bool down, int count)
{
    if (!mEditor || mEditor->lineCount() <= 0)
        return;
    int page = std::max(1, mEditor->linesInWindow() - 2);
    int delta = page * std::max(1, count) * (down ? 1 : -1);
    int targetLine = std::clamp(mEditor->caretLine() + delta, 0, mEditor->lineCount() - 1);
    mEditor->setCaretPosCentered(CharPos{firstNonBlankCol(targetLine), targetLine});
    if (mMode == VimSubMode::Visual || mMode == VimSubMode::VisualLine)
        updateVisualSelection();
}

bool VimModeHandler::handleNormalOrVisualKey(QKeyEvent *event)
{
    const int key = event->key();
    const Qt::KeyboardModifiers mods = event->modifiers();
    const bool hasCtrl = (mods & Qt::ControlModifier);
    const bool inVisual = (mMode == VimSubMode::Visual || mMode == VimSubMode::VisualLine);

    // Escape / Ctrl+[ always cancels pending or exits Visual back to Normal
    if (key == Qt::Key_Escape || (hasCtrl && key == Qt::Key_BracketLeft)) {
        resetToNormal(false);
        return true;
    }

    // Ctrl bindings in Normal / Visual mode
    if (hasCtrl) {
        if (key == Qt::Key_R && !inVisual) {
            clearPending();
            if (!mEditor->readOnly()) {
                mEditor->redo();
                mEditor->setCaretPos(clampNormalPos(mEditor->caretPos()));
            }
            notifyStateChanged();
            return true;
        }
        if (key == Qt::Key_D) {
            int cnt = consumeCount(1);
            clearPending();
            scrollHalfPage(true, cnt);
            notifyStateChanged();
            return true;
        }
        if (key == Qt::Key_U) {
            int cnt = consumeCount(1);
            clearPending();
            scrollHalfPage(false, cnt);
            notifyStateChanged();
            return true;
        }
        if (key == Qt::Key_B) {
            int cnt = consumeCount(1);
            clearPending();
            scrollFullPage(false, cnt);
            notifyStateChanged();
            return true;
        }
        // Let other IDE Ctrl shortcuts (Ctrl+S, Ctrl+F, Ctrl+C, Ctrl+V, Ctrl+W, Ctrl+N, etc.) work normally!
        return false;
    }

    // Arrow keys, Home/End/PageUp/PageDown work naturally in Normal & Visual modes
    if (key == Qt::Key_Left || key == Qt::Key_Right || key == Qt::Key_Up || key == Qt::Key_Down
        || key == Qt::Key_Home || key == Qt::Key_End || key == Qt::Key_PageUp || key == Qt::Key_PageDown) {
        int cnt = consumeCount(1);
        clearPending();
        if (key == Qt::Key_PageDown) {
            scrollFullPage(true, cnt);
        } else if (key == Qt::Key_PageUp) {
            scrollFullPage(false, cnt);
        } else {
            QChar mapped;
            if (key == Qt::Key_Left) mapped = QLatin1Char('h');
            else if (key == Qt::Key_Right) mapped = QLatin1Char('l');
            else if (key == Qt::Key_Up) mapped = QLatin1Char('k');
            else if (key == Qt::Key_Down) mapped = QLatin1Char('j');
            else if (key == Qt::Key_Home) mapped = QLatin1Char('0');
            else if (key == Qt::Key_End) mapped = QLatin1Char('$');
            MotionResult mr = computeSimpleMotion(mapped, cnt);
            if (mr.valid) {
                mEditor->setCaretPos(mr.target);
                if (inVisual)
                    updateVisualSelection();
            }
        }
        notifyStateChanged();
        return true;
    }

    if (key == Qt::Key_Backspace) {
        int cnt = consumeCount(1);
        clearPending();
        MotionResult mr = computeSimpleMotion(QLatin1Char('h'), cnt);
        if (mr.valid) {
            mEditor->setCaretPos(mr.target);
            if (inVisual)
                updateVisualSelection();
        }
        notifyStateChanged();
        return true;
    }

    if (key == Qt::Key_Return || key == Qt::Key_Enter) {
        int cnt = consumeCount(1);
        clearPending();
        int nl = std::min(std::max(0, mEditor->lineCount() - 1), mEditor->caretLine() + cnt);
        mEditor->setCaretPos(CharPos{firstNonBlankCol(nl), nl});
        if (inVisual)
            updateVisualSelection();
        notifyStateChanged();
        return true;
    }

    const QString text = event->text();
    if (text.isEmpty() || !text[0].isPrint())
        return true;

    const QChar ch = text[0];
    mTransientMessage.clear();

    // 1. Waiting for single replacement character (`r<c>`)
    if (mWaitingReplaceChar) {
        int cnt = consumeCount(1);
        clearPending();
        replaceCharUnderCursor(ch, cnt);
        notifyStateChanged();
        return true;
    }

    // 2. Waiting for find/till character (`f<c>`, `F<c>`, `t<c>`, `T<c>`)
    if (mPendingFind != CharMotionKind::None) {
        CharMotionKind kind = mPendingFind;
        PendingOp op = mPendingOp;
        int cnt = consumeCount(1);
        clearPending();
        sLastFindKind = kind;
        sLastFindChar = ch;

        CharPos before = mEditor->caretPos();
        MotionResult mr = computeCharFindMotion(kind, ch, cnt);
        if (mr.valid) {
            if (op != PendingOp::None && !inVisual) {
                RangeResult r;
                r.valid = true;
                if (before <= mr.target) {
                    r.start = before;
                    r.end = CharPos{mr.target.ch + (mr.inclusive ? 1 : 0), mr.target.line};
                } else {
                    r.start = mr.target;
                    r.end = before;
                }
                applyOperatorRange(op, r);
            } else {
                mEditor->setCaretPos(mr.target);
                if (inVisual)
                    updateVisualSelection();
            }
        }
        notifyStateChanged();
        return true;
    }

    // 3. Waiting for text-object target (`i<obj>` or `a<obj>`)
    if (mPendingPrefix == QLatin1Char('i') || mPendingPrefix == QLatin1Char('a')) {
        bool inner = (mPendingPrefix == QLatin1Char('i'));
        PendingOp op = mPendingOp;
        clearPending();
        RangeResult r = computeTextObject(inner, ch);
        if (r.valid) {
            if (inVisual) {
                mVisualAnchor = r.start;
                mEditor->setCaretPos(CharPos{std::max(0, r.end.ch - 1), r.end.line});
                updateVisualSelection();
            } else if (op != PendingOp::None) {
                applyOperatorRange(op, r);
            }
        }
        notifyStateChanged();
        return true;
    }

    // 4. Waiting for second char after `g` or `z`
    if (mPendingPrefix == QLatin1Char('g')) {
        PendingOp op = mPendingOp;
        int cnt = consumeCount(1);
        clearPending();
        if (ch == QLatin1Char('g') || ch == QLatin1Char('e')) {
            CharPos before = mEditor->caretPos();
            MotionResult mr = computeGPrefixMotion(ch, cnt);
            if (mr.valid) {
                if (op != PendingOp::None && !inVisual) {
                    RangeResult r;
                    r.valid = true;
                    r.linewise = mr.linewise;
                    r.start = before;
                    r.end = mr.target;
                    applyOperatorRange(op, r);
                } else {
                    mEditor->setCaretPos(mr.target);
                    if (inVisual)
                        updateVisualSelection();
                }
            }
        }
        notifyStateChanged();
        return true;
    }
    if (mPendingPrefix == QLatin1Char('z')) {
        clearPending();
        if (ch == QLatin1Char('z'))
            centerCurrentLine();
        else if (ch == QLatin1Char('t'))
            mEditor->setTopLineSegment(mEditor->caretLine(), 0);
        else if (ch == QLatin1Char('b'))
            mEditor->setTopLineSegment(std::max(0, mEditor->caretLine() - std::max(1, mEditor->linesInWindow()) + 1), 0);
        notifyStateChanged();
        return true;
    }

    // 5. Numeric count prefix ('1'-'9', or '0' if count already started)
    if (ch.isDigit() && (ch != QLatin1Char('0') || !mCountBuf.isEmpty())) {
        if (mCountBuf.length() < 5)
            mCountBuf += ch;
        notifyStateChanged();
        return true;
    }

    // 6. Prefix starters: g, z, f/F/t/T, i/a (when operator pending or in Visual)
    if (ch == QLatin1Char('g') || ch == QLatin1Char('z')) {
        mPendingPrefix = ch;
        notifyStateChanged();
        return true;
    }
    if (ch == QLatin1Char('f') || ch == QLatin1Char('F') || ch == QLatin1Char('t') || ch == QLatin1Char('T')) {
        if (ch == QLatin1Char('f')) mPendingFind = CharMotionKind::FindForward;
        else if (ch == QLatin1Char('F')) mPendingFind = CharMotionKind::FindBackward;
        else if (ch == QLatin1Char('t')) mPendingFind = CharMotionKind::TillForward;
        else mPendingFind = CharMotionKind::TillBackward;
        notifyStateChanged();
        return true;
    }
    if ((mPendingOp != PendingOp::None || inVisual)
        && (ch == QLatin1Char('i') || ch == QLatin1Char('a'))) {
        mPendingPrefix = ch;
        notifyStateChanged();
        return true;
    }

    // 7. Visual mode actions
    if (inVisual) {
        if (ch == QLatin1Char('v')) {
            if (mMode == VimSubMode::Visual)
                resetToNormal(false);
            else {
                mMode = VimSubMode::Visual;
                updateVisualSelection();
                notifyStateChanged();
            }
            return true;
        }
        if (ch == QLatin1Char('V')) {
            if (mMode == VimSubMode::VisualLine)
                resetToNormal(false);
            else {
                mMode = VimSubMode::VisualLine;
                updateVisualSelection();
                notifyStateChanged();
            }
            return true;
        }
        if (ch == QLatin1Char('o')) {
            CharPos cur = mEditor->caretPos();
            CharPos tmp = mVisualAnchor;
            mVisualAnchor = cur;
            mEditor->setCaretPos(tmp);
            updateVisualSelection();
            return true;
        }
        if (ch == QLatin1Char('d') || ch == QLatin1Char('x')
            || ch == QLatin1Char('c') || ch == QLatin1Char('s')
            || ch == QLatin1Char('y') || ch == QLatin1Char('>') || ch == QLatin1Char('<')) {
            RangeResult r;
            r.valid = true;
            r.linewise = (mMode == VimSubMode::VisualLine);
            r.start = mEditor->selBegin();
            r.end = mEditor->selEnd();
            PendingOp op = PendingOp::Delete;
            if (ch == QLatin1Char('c') || ch == QLatin1Char('s')) op = PendingOp::Change;
            else if (ch == QLatin1Char('y')) op = PendingOp::Yank;
            else if (ch == QLatin1Char('>')) op = PendingOp::Indent;
            else if (ch == QLatin1Char('<')) op = PendingOp::Unindent;
            clearPending();
            applyOperatorRange(op, r);
            if (op != PendingOp::Change)
                setMode(VimSubMode::Normal);
            return true;
        }
        if (ch == QLatin1Char('~')) { transformVisualCase(0); return true; }
        if (ch == QLatin1Char('u')) { transformVisualCase(1); return true; }
        if (ch == QLatin1Char('U')) { transformVisualCase(2); return true; }
        if (ch == QLatin1Char('p') || ch == QLatin1Char('P')) {
            if (!mEditor->readOnly()) {
                bool lw = false;
                QString txt = readYankText(lw);
                CharPos s = mEditor->selBegin();
                mEditor->beginEditing();
                mEditor->setSelText(txt);
                mEditor->endEditing();
                resetToNormal(false);
                mEditor->setCaretPos(clampNormalPos(s));
            }
            return true;
        }
    }

    // 8. Operator keys (d, c, y, >, <) and doubled linewise operators (dd, cc, yy, >>, <<)
    auto toOp = [](QChar c) -> PendingOp {
        switch (c.unicode()) {
        case 'd': return PendingOp::Delete;
        case 'c': return PendingOp::Change;
        case 'y': return PendingOp::Yank;
        case '>': return PendingOp::Indent;
        case '<': return PendingOp::Unindent;
        default:  return PendingOp::None;
        }
    };
    PendingOp keyOp = toOp(ch);
    if (!inVisual && keyOp != PendingOp::None) {
        if (mPendingOp == keyOp) {
            int cnt = consumeCount(1);
            clearPending();
            int curLine = mEditor->caretLine();
            RangeResult r;
            r.valid = true;
            r.linewise = true;
            r.start = CharPos{0, curLine};
            r.end = CharPos{0, std::min(std::max(0, mEditor->lineCount() - 1), curLine + cnt - 1)};
            applyOperatorRange(keyOp, r);
            notifyStateChanged();
            return true;
        }
        if (mPendingOp == PendingOp::None) {
            mPendingOp = keyOp;
            notifyStateChanged();
            return true;
        }
        clearPending();
        notifyStateChanged();
        return true;
    }

    // 9. Motions (also feed pending operators in Normal mode or extend selection in Visual mode!)
    if (ch == QLatin1Char(';') || ch == QLatin1Char(',')) {
        if (sLastFindKind != CharMotionKind::None && !sLastFindChar.isNull()) {
            CharMotionKind kind = sLastFindKind;
            if (ch == QLatin1Char(',')) {
                if (kind == CharMotionKind::FindForward) kind = CharMotionKind::FindBackward;
                else if (kind == CharMotionKind::FindBackward) kind = CharMotionKind::FindForward;
                else if (kind == CharMotionKind::TillForward) kind = CharMotionKind::TillBackward;
                else if (kind == CharMotionKind::TillBackward) kind = CharMotionKind::TillForward;
            }
            PendingOp op = mPendingOp;
            int cnt = consumeCount(1);
            clearPending();
            CharPos before = mEditor->caretPos();
            MotionResult mr = computeCharFindMotion(kind, sLastFindChar, cnt);
            if (mr.valid) {
                if (op != PendingOp::None && !inVisual) {
                    RangeResult r;
                    r.valid = true;
                    if (before <= mr.target) {
                        r.start = before;
                        r.end = CharPos{mr.target.ch + (mr.inclusive ? 1 : 0), mr.target.line};
                    } else {
                        r.start = mr.target;
                        r.end = before;
                    }
                    applyOperatorRange(op, r);
                } else {
                    mEditor->setCaretPos(mr.target);
                    if (inVisual)
                        updateVisualSelection();
                }
            }
        }
        notifyStateChanged();
        return true;
    }

    {
        const bool hadCount = !mCountBuf.isEmpty();
        int cnt = consumeCount(1);
        MotionResult mr;
        if (ch == QLatin1Char('G')) {
            int total = mEditor->lineCount();
            if (total > 0) {
                mr.valid = true;
                mr.linewise = true;
                int nl = hadCount ? std::clamp(cnt - 1, 0, total - 1) : (total - 1);
                mr.target = CharPos{firstNonBlankCol(nl), nl};
            }
        } else {
            mr = computeSimpleMotion(ch, cnt);
        }

        if (mr.valid) {
            PendingOp op = mPendingOp;
            clearPending();
            CharPos before = mEditor->caretPos();
            if (op != PendingOp::None && !inVisual) {
                RangeResult r;
                r.valid = true;
                r.linewise = mr.linewise;
                if (mr.linewise) {
                    r.start = before;
                    r.end = mr.target;
                } else if (before <= mr.target) {
                    r.start = before;
                    int endCh = mr.target.ch + (mr.inclusive ? 1 : 0);
                    int lineLen = mEditor->lineText(mr.target.line).length();
                    // Vim special case: `cw` does not consume trailing space after word
                    if (op == PendingOp::Change && ch == QLatin1Char('w') && mr.target.line == before.line) {
                        const QString ln = mEditor->lineText(before.line);
                        int p = before.ch;
                        if (p < ln.length() && !ln[p].isSpace()) {
                            int cls = charClass(ln[p], false);
                            while (p < ln.length() && charClass(ln[p], false) == cls)
                                ++p;
                            endCh = p;
                        }
                    }
                    r.end = CharPos{std::min(lineLen, endCh), mr.target.line};
                } else {
                    r.start = mr.target;
                    r.end = before;
                }
                applyOperatorRange(op, r);
            } else {
                mEditor->setCaretPos(mr.target);
                if (inVisual)
                    updateVisualSelection();
            }
            notifyStateChanged();
            return true;
        }
        // Restore count if this wasn't a motion
        if (hadCount)
            mCountBuf = QString::number(cnt);
    }

    // If an unknown key arrived while an operator was pending, cancel cleanly
    if (mPendingOp != PendingOp::None) {
        clearPending();
        notifyStateChanged();
        return true;
    }

    // 10. Normal-mode single-key commands
    int cnt = consumeCount(1);
    clearPending();

    switch (ch.unicode()) {
    // Enter Insert / Replace / Visual / Command modes
    case 'i':
        if (!mEditor->readOnly())
            setMode(VimSubMode::Insert);
        return true;
    case 'I':
        if (!mEditor->readOnly()) {
            mEditor->setCaretPos(CharPos{firstNonBlankCol(mEditor->caretLine()), mEditor->caretLine()});
            setMode(VimSubMode::Insert);
        }
        return true;
    case 'a':
        if (!mEditor->readOnly()) {
            CharPos p = mEditor->caretPos();
            int len = mEditor->lineText(p.line).length();
            if (p.ch < len)
                p.ch += 1;
            mEditor->setCaretPos(p);
            setMode(VimSubMode::Insert);
        }
        return true;
    case 'A':
        if (!mEditor->readOnly()) {
            int l = mEditor->caretLine();
            mEditor->setCaretPos(CharPos{mEditor->lineText(l).length(), l});
            setMode(VimSubMode::Insert);
        }
        return true;
    case 'o':
        openNewLine(true);
        return true;
    case 'O':
        openNewLine(false);
        return true;
    case 'R':
        if (!mEditor->readOnly())
            setMode(VimSubMode::Replace);
        return true;
    case 'v':
        mVisualAnchor = clampNormalPos(mEditor->caretPos());
        setMode(VimSubMode::Visual);
        updateVisualSelection();
        return true;
    case 'V':
        mVisualAnchor = clampNormalPos(mEditor->caretPos());
        setMode(VimSubMode::VisualLine);
        updateVisualSelection();
        return true;
    case ':':
    case '/':
    case '?':
        mCmdPrefix = ch;
        mCmdBuffer.clear();
        setMode(VimSubMode::CommandLine);
        return true;

    // Single-key edits
    case 'x':
        deleteSingleChar(true, cnt);
        notifyStateChanged();
        return true;
    case 'X':
        deleteSingleChar(false, cnt);
        notifyStateChanged();
        return true;
    case 's': {
        if (!mEditor->readOnly()) {
            CharPos p = mEditor->caretPos();
            int len = mEditor->lineText(p.line).length();
            RangeResult r;
            r.valid = true;
            r.start = p;
            r.end = CharPos{std::min(len, p.ch + cnt), p.line};
            applyOperatorRange(PendingOp::Change, r);
        }
        return true;
    }
    case 'S': {
        int l = mEditor->caretLine();
        deleteLineRange(l, std::min(std::max(0, mEditor->lineCount() - 1), l + cnt - 1), true);
        return true;
    }
    case 'D': {
        CharPos p = mEditor->caretPos();
        RangeResult r;
        r.valid = true;
        r.start = p;
        r.end = CharPos{mEditor->lineText(p.line).length(), p.line};
        applyOperatorRange(PendingOp::Delete, r);
        notifyStateChanged();
        return true;
    }
    case 'C': {
        CharPos p = mEditor->caretPos();
        RangeResult r;
        r.valid = true;
        r.start = p;
        r.end = CharPos{mEditor->lineText(p.line).length(), p.line};
        applyOperatorRange(PendingOp::Change, r);
        return true;
    }
    case 'Y': {
        int l = mEditor->caretLine();
        yankLineRange(l, std::min(std::max(0, mEditor->lineCount() - 1), l + cnt - 1));
        return true;
    }
    case 'r':
        if (!mEditor->readOnly()) {
            mCountBuf = (cnt > 1) ? QString::number(cnt) : QString();
            mWaitingReplaceChar = true;
            notifyStateChanged();
        }
        return true;
    case 'p':
        pasteRegister(true, cnt);
        notifyStateChanged();
        return true;
    case 'P':
        pasteRegister(false, cnt);
        notifyStateChanged();
        return true;
    case 'u':
        if (!mEditor->readOnly()) {
            for (int i = 0; i < cnt; ++i)
                mEditor->undo();
            mEditor->setCaretPos(clampNormalPos(mEditor->caretPos()));
        }
        notifyStateChanged();
        return true;
    case 'J':
        joinLines(cnt);
        notifyStateChanged();
        return true;
    case '~':
        toggleCaseUnderCursor(cnt);
        notifyStateChanged();
        return true;

    // Search repeat & word search
    case 'n':
        for (int i = 0; i < cnt; ++i)
            executeSearch(sLastSearch, sLastSearchForward, false);
        return true;
    case 'N':
        for (int i = 0; i < cnt; ++i)
            executeSearch(sLastSearch, !sLastSearchForward, false);
        return true;
    case '*':
        searchWordUnderCursor(true);
        return true;
    case '#':
        searchWordUnderCursor(false);
        return true;

    default:
        // Consume unhandled printable keys in Normal/Visual mode so they don't type into code
        notifyStateChanged();
        return true;
    }
}
