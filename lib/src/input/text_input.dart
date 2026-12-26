library;

import 'dart:math' as math;

import '../core/geometry.dart';

/// A UTF-16 code-unit range inside a [String].
///
/// For selections, [start] is the anchor (base) and [end] is the active caret
/// (extent), so `start > end` is valid when dragging or extending left.
final class TextRange {
  const TextRange({required this.start, required this.end});

  const TextRange.collapsed(int offset) : start = offset, end = offset;

  static const TextRange empty = TextRange(start: -1, end: -1);

  final int start;
  final int end;

  bool get isValid => start >= 0 && end >= 0;
  bool get isCollapsed => start == end;
  int get min => start < end ? start : end;
  int get max => start > end ? start : end;
  int get length => isValid ? (max - min) : 0;

  TextRange clamp(int textLength) {
    if (!isValid) return TextRange.empty;
    return TextRange(
      start: start.clamp(0, textLength),
      end: end.clamp(0, textLength),
    );
  }

  String textInside(String text) {
    if (!isValid || isCollapsed) return '';
    final TextRange r = clamp(text.length);
    return text.substring(r.min, r.max);
  }

  @override
  bool operator ==(Object other) =>
      other is TextRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TextRange($start..$end)';
}

/// Immutable snapshot of an editable text field's content, selection, and
/// active IME composing (marked) range.
final class TextEditingValue {
  const TextEditingValue({
    this.text = '',
    this.selection = const TextRange.collapsed(0),
    this.composing = TextRange.empty,
  });

  final String text;
  final TextRange selection;
  final TextRange composing;

  bool get hasComposing => composing.isValid && !composing.isCollapsed;

  TextEditingValue copyWith({
    String? text,
    TextRange? selection,
    TextRange? composing,
  }) {
    final String nextText = text ?? this.text;
    final TextRange nextSel = (selection ?? this.selection).clamp(
      nextText.length,
    );
    final TextRange rawComp = composing ?? this.composing;
    final TextRange nextComp = rawComp.isValid
        ? rawComp.clamp(nextText.length)
        : TextRange.empty;
    return TextEditingValue(
      text: nextText,
      selection: nextSel,
      composing: nextComp,
    );
  }

  /// Applies an IME `insertText` commit (ASCII, CJK candidate, emoji, dictation).
  TextEditingValue insertText(
    String inserted, {
    int replaceStart = -1,
    int replaceLength = 0,
  }) {
    final TextRange target = _resolveTargetRange(replaceStart, replaceLength);
    final String nextText =
        text.substring(0, target.min) + inserted + text.substring(target.max);
    final int caret = target.min + inserted.length;
    return TextEditingValue(
      text: nextText,
      selection: TextRange.collapsed(caret),
      composing: TextRange.empty,
    );
  }

  /// Applies an IME `setMarkedText` composing update (e.g. live Pinyin / Kana).
  TextEditingValue setMarkedText(
    String marked, {
    int selStart = -1,
    int selLength = 0,
    int replaceStart = -1,
    int replaceLength = 0,
  }) {
    final TextRange target = _resolveTargetRange(replaceStart, replaceLength);
    final String nextText =
        text.substring(0, target.min) + marked + text.substring(target.max);
    if (marked.isEmpty) {
      return TextEditingValue(
        text: nextText,
        selection: TextRange.collapsed(target.min),
        composing: TextRange.empty,
      );
    }
    final int compStart = target.min;
    final int compEnd = compStart + marked.length;
    final int relStart = selStart < 0
        ? marked.length
        : selStart.clamp(0, marked.length);
    final int relLen = selLength < 0
        ? 0
        : selLength.clamp(0, marked.length - relStart);
    return TextEditingValue(
      text: nextText,
      selection: TextRange(
        start: compStart + relStart,
        end: compStart + relStart + relLen,
      ),
      composing: TextRange(start: compStart, end: compEnd),
    );
  }

  TextEditingValue unmarkText() => copyWith(composing: TextRange.empty);

  TextRange _resolveTargetRange(int replaceStart, int replaceLength) {
    if (replaceStart >= 0) {
      final int s = replaceStart.clamp(0, text.length);
      final int e = (s + math.max(0, replaceLength)).clamp(0, text.length).toInt();
      return TextRange(start: s, end: e);
    }
    if (hasComposing) {
      return composing.clamp(text.length);
    }
    return selection.clamp(text.length);
  }

  /// Applies a normalized desktop editing command (from macOS
  /// `doCommandBySelector:` / Edit menu or cross-platform keybindings).
  TextEditingValue applyCommand(
    String command, {
    required String Function() readClipboard,
    required void Function(String value) writeClipboard,
  }) {
    final TextRange sel = selection.clamp(text.length);
    switch (command) {
      case 'selectAll':
        return TextEditingValue(
          text: text,
          selection: TextRange(start: 0, end: text.length),
          composing: TextRange.empty,
        );
      case 'copy':
        if (!sel.isCollapsed) {
          writeClipboard(sel.textInside(text));
        }
        return this;
      case 'cut':
        if (!sel.isCollapsed) {
          writeClipboard(sel.textInside(text));
          return insertText('');
        }
        return this;
      case 'paste':
        final String clip = readClipboard().replaceAll('\r\n', ' ').replaceAll('\n', ' ');
        if (clip.isEmpty) return this;
        return insertText(clip);
      case 'deleteBackward':
        if (!sel.isCollapsed) return insertText('');
        if (sel.end <= 0) return this;
        final int prev = _prevCodePoint(text, sel.end);
        return TextEditingValue(
          text: text.substring(0, prev) + text.substring(sel.end),
          selection: TextRange.collapsed(prev),
          composing: TextRange.empty,
        );
      case 'deleteForward':
        if (!sel.isCollapsed) return insertText('');
        if (sel.end >= text.length) return this;
        final int next = _nextCodePoint(text, sel.end);
        return TextEditingValue(
          text: text.substring(0, sel.end) + text.substring(next),
          selection: TextRange.collapsed(sel.end),
          composing: TextRange.empty,
        );
      case 'deleteWordBackward':
        if (!sel.isCollapsed) return insertText('');
        final int prev = _prevWordBoundary(text, sel.end);
        return TextEditingValue(
          text: text.substring(0, prev) + text.substring(sel.end),
          selection: TextRange.collapsed(prev),
          composing: TextRange.empty,
        );
      case 'deleteWordForward':
        if (!sel.isCollapsed) return insertText('');
        final int next = _nextWordBoundary(text, sel.end);
        return TextEditingValue(
          text: text.substring(0, sel.end) + text.substring(next),
          selection: TextRange.collapsed(sel.end),
          composing: TextRange.empty,
        );
      case 'deleteToBeginningOfLine':
        if (!sel.isCollapsed) return insertText('');
        return TextEditingValue(
          text: text.substring(sel.end),
          selection: const TextRange.collapsed(0),
          composing: TextRange.empty,
        );
      case 'deleteToEndOfLine':
        if (!sel.isCollapsed) return insertText('');
        return TextEditingValue(
          text: text.substring(0, sel.end),
          selection: TextRange.collapsed(sel.end),
          composing: TextRange.empty,
        );
      case 'moveLeft':
        final int target = sel.isCollapsed
            ? _prevCodePoint(text, sel.end)
            : sel.min;
        return copyWith(
          selection: TextRange.collapsed(target),
          composing: TextRange.empty,
        );
      case 'moveRight':
        final int target = sel.isCollapsed
            ? _nextCodePoint(text, sel.end)
            : sel.max;
        return copyWith(
          selection: TextRange.collapsed(target),
          composing: TextRange.empty,
        );
      case 'moveLeftAndModifySelection':
        return copyWith(
          selection: TextRange(
            start: sel.start,
            end: _prevCodePoint(text, sel.end),
          ),
          composing: TextRange.empty,
        );
      case 'moveRightAndModifySelection':
        return copyWith(
          selection: TextRange(
            start: sel.start,
            end: _nextCodePoint(text, sel.end),
          ),
          composing: TextRange.empty,
        );
      case 'moveWordLeft':
        return copyWith(
          selection: TextRange.collapsed(_prevWordBoundary(text, sel.end)),
          composing: TextRange.empty,
        );
      case 'moveWordRight':
        return copyWith(
          selection: TextRange.collapsed(_nextWordBoundary(text, sel.end)),
          composing: TextRange.empty,
        );
      case 'moveWordLeftAndModifySelection':
        return copyWith(
          selection: TextRange(
            start: sel.start,
            end: _prevWordBoundary(text, sel.end),
          ),
          composing: TextRange.empty,
        );
      case 'moveWordRightAndModifySelection':
        return copyWith(
          selection: TextRange(
            start: sel.start,
            end: _nextWordBoundary(text, sel.end),
          ),
          composing: TextRange.empty,
        );
      case 'moveToBeginningOfLine':
        return copyWith(
          selection: const TextRange.collapsed(0),
          composing: TextRange.empty,
        );
      case 'moveToEndOfLine':
        return copyWith(
          selection: TextRange.collapsed(text.length),
          composing: TextRange.empty,
        );
      case 'moveToBeginningOfLineAndModifySelection':
        return copyWith(
          selection: TextRange(start: sel.start, end: 0),
          composing: TextRange.empty,
        );
      case 'moveToEndOfLineAndModifySelection':
        return copyWith(
          selection: TextRange(start: sel.start, end: text.length),
          composing: TextRange.empty,
        );
      default:
        return this;
    }
  }

  static bool _isLowSurrogate(int cu) => cu >= 0xDC00 && cu <= 0xDFFF;
  static bool _isHighSurrogate(int cu) => cu >= 0xD800 && cu <= 0xDBFF;

  static int _prevCodePoint(String s, int index) {
    if (index <= 0) return 0;
    int i = index - 1;
    if (i > 0 && _isLowSurrogate(s.codeUnitAt(i)) && _isHighSurrogate(s.codeUnitAt(i - 1))) {
      i -= 1;
    }
    return i;
  }

  static int _nextCodePoint(String s, int index) {
    if (index >= s.length) return s.length;
    int i = index + 1;
    if (i < s.length && _isHighSurrogate(s.codeUnitAt(index)) && _isLowSurrogate(s.codeUnitAt(i))) {
      i += 1;
    }
    return i;
  }

  static bool _isWordChar(int cu) =>
      (cu >= 0x30 && cu <= 0x39) ||
      (cu >= 0x41 && cu <= 0x5A) ||
      (cu >= 0x61 && cu <= 0x7A) ||
      cu == 0x5F ||
      cu >= 0x80;

  static int _prevWordBoundary(String s, int index) {
    int i = _prevCodePoint(s, index);
    while (i > 0 && !_isWordChar(s.codeUnitAt(i))) {
      i = _prevCodePoint(s, i);
    }
    while (i > 0 && _isWordChar(s.codeUnitAt(_prevCodePoint(s, i)))) {
      i = _prevCodePoint(s, i);
    }
    return i;
  }

  static int _nextWordBoundary(String s, int index) {
    int i = index;
    while (i < s.length && !_isWordChar(s.codeUnitAt(i))) {
      i = _nextCodePoint(s, i);
    }
    while (i < s.length && _isWordChar(s.codeUnitAt(i))) {
      i = _nextCodePoint(s, i);
    }
    return i;
  }

  @override
  bool operator ==(Object other) =>
      other is TextEditingValue &&
      other.text == text &&
      other.selection == selection &&
      other.composing == composing;

  @override
  int get hashCode => Object.hash(text, selection, composing);
}

/// Implemented by self-drawn text input widgets that connect to the OS IME.
abstract interface class TextInputClient {
  TextEditingValue get currentTextEditingValue;
  void updateEditingValue(TextEditingValue value);
  void onTextInputAction(String action);
}

/// Active connection handle between a focused [TextInputClient] and the host
/// platform's IME context (e.g. macOS `NSTextInputClient`, Windows TSF,
/// Wayland `text-input-v3`, or [HeadlessBackend]).
abstract interface class TextInputConnection {
  bool get attached;
  void setEditingState(TextEditingValue value);
  void setCaretRect(Rect rect);
  void close();
}
