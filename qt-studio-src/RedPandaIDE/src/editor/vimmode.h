/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * M4++ Lightweight Native Vim Mode Engine
 */
#ifndef M4_VIMMODE_H
#define M4_VIMMODE_H

#include <QChar>
#include <QKeyEvent>
#include <QString>
#include <functional>
#include "qsynedit/types.h"

class Editor;

enum class VimSubMode {
    Normal,
    Insert,
    Visual,
    VisualLine,
    Replace,
    CommandLine
};

class VimModeHandler
{
public:
    using StateChangedCallback = std::function<void()>;
    using ExCommandCallback = std::function<void(const QString &cmd)>;

    explicit VimModeHandler(Editor *editor);

    bool isEnabled() const { return mEnabled; }
    void setEnabled(bool enabled);

    VimSubMode mode() const { return mMode; }
    QString modeShortName() const;
    QString statusBadgeText() const;
    QString commandLineText() const;
    QString pendingKeysText() const;
    QString transientMessage() const { return mTransientMessage; }

    void setStateChangedCallback(StateChangedCallback cb) { mOnStateChanged = std::move(cb); }
    void setExCommandCallback(ExCommandCallback cb) { mOnExCommand = std::move(cb); }

    bool wantsShortcutOverride(QKeyEvent *event) const;
    bool handleKeyPress(QKeyEvent *event);
    void syncCaretShape();
    void resetToNormal(bool stepLeft = false);

private:
    enum class PendingOp {
        None,
        Delete,
        Change,
        Yank,
        Indent,
        Unindent
    };

    enum class CharMotionKind {
        None,
        FindForward,
        FindBackward,
        TillForward,
        TillBackward
    };

    struct MotionResult {
        bool valid = false;
        bool linewise = false;
        bool inclusive = false;
        QSynedit::CharPos target{0, 0};
    };

    struct RangeResult {
        bool valid = false;
        bool linewise = false;
        QSynedit::CharPos start{0, 0};
        QSynedit::CharPos end{0, 0}; // exclusive in charwise; start.line..end.line inclusive in linewise
    };

    bool handleNormalOrVisualKey(QKeyEvent *event);
    bool handleInsertKey(QKeyEvent *event);
    bool handleReplaceKey(QKeyEvent *event);
    bool handleCommandLineKey(QKeyEvent *event);

    void setMode(VimSubMode mode);
    void clearPending();
    void notifyStateChanged();
    void setTransientMessage(const QString &msg);

    int consumeCount(int fallback = 1);
    QSynedit::CharPos clampNormalPos(QSynedit::CharPos pos) const;
    int firstNonBlankCol(int line) const;
    int lineLastCharCol(int line) const;

    // Motions
    MotionResult computeSimpleMotion(QChar key, int count) const;
    MotionResult computeCharFindMotion(CharMotionKind kind, QChar targetCh, int count) const;
    MotionResult computeGPrefixMotion(QChar secondKey, int count) const;
    RangeResult computeTextObject(bool inner, QChar objChar) const;
    QSynedit::CharPos moveWordForward(QSynedit::CharPos pos, bool bigWord, int count) const;
    QSynedit::CharPos moveWordEnd(QSynedit::CharPos pos, bool bigWord, int count) const;
    QSynedit::CharPos moveWordBackward(QSynedit::CharPos pos, bool bigWord, int count) const;
    QSynedit::CharPos moveParagraph(QSynedit::CharPos pos, bool forward, int count) const;

    // Selection & editing helpers
    void updateVisualSelection();
    void applyOperatorRange(PendingOp op, const RangeResult &range);
    void deleteLineRange(int firstLine, int lastLine, bool intoInsert);
    void yankLineRange(int firstLine, int lastLine);
    void indentLineRange(int firstLine, int lastLine, bool indent);
    void pasteRegister(bool after, int count);
    void openNewLine(bool below);
    void joinLines(int count);
    void toggleCaseUnderCursor(int count);
    void transformVisualCase(int mode); // 0=toggle, 1=lower, 2=upper
    void deleteSingleChar(bool forward, int count);
    void replaceCharUnderCursor(QChar ch, int count);
    void executeSearch(const QString &pattern, bool forward, bool fromCurrentPos = false);
    void searchWordUnderCursor(bool forward);
    void executeExCommand(const QString &rawCmd);
    void centerCurrentLine();
    void scrollHalfPage(bool down, int count);
    void scrollFullPage(bool down, int count);

    static void storeYank(const QString &text, bool linewise);
    static QString readYankText(bool &outLinewise);

    Editor *mEditor;
    bool mEnabled = false;
    VimSubMode mMode = VimSubMode::Normal;

    // Pending command parser state
    QString mCountBuf;
    PendingOp mPendingOp = PendingOp::None;
    QChar mPendingPrefix;       // 'g', 'z', 'i', 'a' (text-obj modifier)
    CharMotionKind mPendingFind = CharMotionKind::None;
    bool mWaitingReplaceChar = false;

    // Visual mode state
    QSynedit::CharPos mVisualAnchor{0, 0};

    // Command-line (: / ?) state
    QChar mCmdPrefix;           // ':', '/', '?'
    QString mCmdBuffer;
    QString mTransientMessage;

    StateChangedCallback mOnStateChanged;
    ExCommandCallback mOnExCommand;

    // Shared across editor tabs (registers & repeat search/find)
    static QString sYankText;
    static bool sYankLinewise;
    static QString sLastSearch;
    static bool sLastSearchForward;
    static CharMotionKind sLastFindKind;
    static QChar sLastFindChar;
};

#endif // M4_VIMMODE_H
