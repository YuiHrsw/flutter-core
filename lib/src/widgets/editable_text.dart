library;

import 'dart:math' as math;

import '../core/animation.dart';
import '../core/binding.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../input/events.dart';
import '../input/text_input.dart';
import '../platform/platform.dart';
import '../scene/glyph_atlas.dart';
import '../scene/scene.dart';
import 'interactive.dart';
import 'text.dart';

/// Lightweight handle linking an enclosing focusable text field (e.g.
/// `M3TextField`, `SearchField`) to its inner [EditableTextLineState] for
/// fallback keyboard events.
final class EditableTextHandle {
  bool Function(KeyEvent event)? _onKeyDown;

  bool handleKeyEvent(KeyEvent event) => _onKeyDown?.call(event) ?? false;
}

/// Self-drawn single-line editable text widget bridged to the host OS IME
/// protocol (`NSTextInputClient` on macOS, TSF on Windows, `text-input-v3` on
/// Wayland, or [HeadlessBackend]).
///
/// Renders proportional & CJK text, selection highlights, IME composing
/// underlines, blinking caret, click/drag selection, horizontal scroll-to-caret,
/// and reports exact window-space caret rects so OS IME candidate windows track
/// the cursor cleanly.
class EditableTextLine extends StatefulWidget {
  const EditableTextLine({
    super.key,
    required this.value,
    required this.onChanged,
    required this.focused,
    required this.style,
    required this.cursorColor,
    required this.selectionColor,
    this.composingUnderlineColor,
    this.placeholder = '',
    this.placeholderColor,
    this.height = 20,
    this.handle,
    this.onSubmitted,
    this.onCancel,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool focused;
  final TextStyle style;
  final Color cursorColor;
  final Color selectionColor;
  final Color? composingUnderlineColor;
  final String placeholder;
  final Color? placeholderColor;
  final double height;
  final EditableTextHandle? handle;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCancel;

  @override
  State<EditableTextLine> createState() => EditableTextLineState();
}

class EditableTextLineState extends State<EditableTextLine>
    implements TextInputClient {
  late TextEditingValue _editingValue;
  TextInputConnection? _connection;
  double _scrollX = 0;
  int? _dragAnchor;

  final AnimationController _blink = AnimationController(
    duration: const Duration(milliseconds: 1060),
    initialValue: 0,
  );

  @override
  TextEditingValue get currentTextEditingValue => _editingValue;

  @override
  void initState() {
    super.initState();
    widget.handle?._onKeyDown = handleKeyEvent;
    _editingValue = TextEditingValue(
      text: widget.value,
      selection: TextRange.collapsed(widget.value.length),
    );
    if (widget.focused) {
      _attach();
    }
  }

  @override
  void didUpdateWidget(covariant EditableTextLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.handle != widget.handle) {
      oldWidget.handle?._onKeyDown = null;
    }
    widget.handle?._onKeyDown = handleKeyEvent;
    if (widget.value != _editingValue.text && !_editingValue.hasComposing) {
      _editingValue = TextEditingValue(
        text: widget.value,
        selection: _editingValue.selection.clamp(widget.value.length),
      );
      _connection?.setEditingState(_editingValue);
    } else if (widget.value != oldWidget.value &&
        widget.value.isEmpty &&
        _editingValue.hasComposing) {
      // Explicit external clear (e.g. Clear button) discards IME composing text.
      _editingValue = const TextEditingValue();
      _connection?.setEditingState(_editingValue);
    }

    if (widget.focused && !oldWidget.focused) {
      _attach();
    } else if (!widget.focused && oldWidget.focused) {
      _detach();
    }
  }

  @override
  void dispose() {
    if (identical(widget.handle?._onKeyDown, handleKeyEvent)) {
      widget.handle?._onKeyDown = null;
    }
    _detach();
    _blink.dispose();
    super.dispose();
  }

  void _attach() {
    if (_connection != null && _connection!.attached) return;
    if (!CoreBinding.instance.isStarted) return;
    _connection = CoreBinding.instance.attachTextInput(this, _editingValue);
    _blink.repeat();
  }

  void _detach() {
    _blink.jumpTo(0);
    if (_editingValue.hasComposing) {
      _editingValue = _editingValue.unmarkText();
      if (_editingValue.text != widget.value) {
        widget.onChanged(_editingValue.text);
      }
    }
    _connection?.close();
    _connection = null;
  }

  void _resetBlink() {
    if (widget.focused) {
      _blink.jumpTo(0);
      _blink.repeat();
    }
  }

  @override
  void updateEditingValue(TextEditingValue value) {
    final bool textChanged = value.text != _editingValue.text;
    _editingValue = value;
    _resetBlink();
    if (textChanged) {
      widget.onChanged(value.text);
    }
    setState(() {});
  }

  @override
  void onTextInputAction(String action) {
    if (action == 'insertNewline') {
      widget.onSubmitted?.call(_editingValue.text);
    } else if (action == 'cancelOperation') {
      if (_editingValue.hasComposing) {
        updateEditingValue(_editingValue.unmarkText());
        _connection?.setEditingState(_editingValue);
      } else {
        widget.onCancel?.call();
      }
    }
  }

  /// Fallback handler for direct [KeyEvent]s (e.g. non-IME backends or
  /// programmatic [AgentDriver.pressKey] calls).
  bool handleKeyEvent(KeyEvent event) {
    final bool hasMeta = (event.modifiers & kModifierMeta) != 0;
    final bool hasCtrl = (event.modifiers & kModifierControl) != 0;
    final bool hasShift = (event.modifiers & kModifierShift) != 0;
    final bool hasAlt = (event.modifiers & kModifierAlt) != 0;
    final bool primary = platformBackend.usesCommandAsPrimary
        ? hasMeta
        : hasCtrl;
    if (primary) {
      final String? cmd = switch (event.key) {
        'a' => 'selectAll',
        'c' => 'copy',
        'x' => 'cut',
        'v' => 'paste',
        'left' =>
          hasShift
              ? 'moveToBeginningOfLineAndModifySelection'
              : 'moveToBeginningOfLine',
        'right' =>
          hasShift
              ? 'moveToEndOfLineAndModifySelection'
              : 'moveToEndOfLine',
        'backspace' => 'deleteToBeginningOfLine',
        _ => null,
      };
      if (cmd != null) {
        final TextEditingValue next = _editingValue.applyCommand(
          cmd,
          readClipboard: CoreBinding.instance.readClipboard,
          writeClipboard: CoreBinding.instance.copyToClipboard,
        );
        updateEditingValue(next);
        _connection?.setEditingState(next);
        return true;
      }
      return false;
    }

    final String? cmd = switch (event.key) {
      'backspace' => hasAlt ? 'deleteWordBackward' : 'deleteBackward',
      'delete' => hasAlt ? 'deleteWordForward' : 'deleteForward',
      'left' => hasAlt
          ? (hasShift ? 'moveWordLeftAndModifySelection' : 'moveWordLeft')
          : (hasShift ? 'moveLeftAndModifySelection' : 'moveLeft'),
      'right' => hasAlt
          ? (hasShift ? 'moveWordRightAndModifySelection' : 'moveWordRight')
          : (hasShift ? 'moveRightAndModifySelection' : 'moveRight'),
      'home' => hasShift
          ? 'moveToBeginningOfLineAndModifySelection'
          : 'moveToBeginningOfLine',
      'end' => hasShift
          ? 'moveToEndOfLineAndModifySelection'
          : 'moveToEndOfLine',
      _ => null,
    };
    if (cmd != null) {
      final TextEditingValue next = _editingValue.applyCommand(
        cmd,
        readClipboard: CoreBinding.instance.readClipboard,
        writeClipboard: CoreBinding.instance.copyToClipboard,
      );
      updateEditingValue(next);
      _connection?.setEditingState(next);
      return true;
    }
    if (event.key == 'enter') {
      onTextInputAction('insertNewline');
      return true;
    }
    if (event.key == 'escape') {
      onTextInputAction('cancelOperation');
      return true;
    }
    if (event.character.isNotEmpty) {
      final TextEditingValue next = _editingValue.insertText(event.character);
      updateEditingValue(next);
      _connection?.setEditingState(next);
      return true;
    }
    return false;
  }

  int _offsetForLocalX(double localX) {
    final String text = _editingValue.text;
    if (text.isEmpty) return 0;
    final double targetX = localX + _scrollX;
    if (targetX <= 0) return 0;

    // Collect valid UTF-16 code-point boundaries so clicks never land inside a
    // surrogate pair.
    final List<int> boundaries = <int>[0];
    int idx = 0;
    while (idx < text.length) {
      final int cu = text.codeUnitAt(idx);
      idx += (cu >= 0xD800 && cu <= 0xDBFF && idx + 1 < text.length) ? 2 : 1;
      boundaries.add(idx);
    }

    int lo = 0;
    int hi = boundaries.length - 1;
    while (lo < hi) {
      final int mid = (lo + hi) >> 1;
      final double w = _measurePrefix(text, boundaries[mid], widget.style);
      if (w < targetX) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo == 0) return 0;
    final double wCurr = _measurePrefix(text, boundaries[lo], widget.style);
    final double wPrev = _measurePrefix(text, boundaries[lo - 1], widget.style);
    return (targetX - wPrev) <= (wCurr - targetX)
        ? boundaries[lo - 1]
        : boundaries[lo];
  }

  void handlePointerDown(double localX, {bool extendSelection = false}) {
    final int offset = _offsetForLocalX(localX);
    final int anchor = extendSelection ? _editingValue.selection.start : offset;
    _dragAnchor = anchor;
    final TextEditingValue next = TextEditingValue(
      text: _editingValue.text,
      selection: TextRange(start: anchor, end: offset),
      composing: TextRange.empty,
    );
    _editingValue = next;
    _resetBlink();
    _connection?.setEditingState(next);
    setState(() {});
  }

  void handlePointerMove(double localX) {
    final int? anchor = _dragAnchor;
    if (anchor == null) return;
    final int offset = _offsetForLocalX(localX);
    if (offset == _editingValue.selection.end &&
        anchor == _editingValue.selection.start) {
      return;
    }
    final TextEditingValue next = TextEditingValue(
      text: _editingValue.text,
      selection: TextRange(start: anchor, end: offset),
      composing: TextRange.empty,
    );
    _editingValue = next;
    _connection?.setEditingState(next);
    setState(() {});
  }

  void handlePointerUp() {
    _dragAnchor = null;
  }

  void _updateScrollForCaret(double caretX, double viewportWidth) {
    final double usable = math.max(1.0, viewportWidth - 3.0);
    if (caretX - _scrollX > usable) {
      _scrollX = caretX - usable;
    } else if (caretX - _scrollX < 0) {
      _scrollX = math.max(0.0, caretX - 8.0);
    }
    final double fullWidth = _measurePrefix(
      _editingValue.text,
      _editingValue.text.length,
      widget.style,
    );
    final double maxScroll = math.max(0.0, fullWidth - usable);
    if (_scrollX > maxScroll) _scrollX = maxScroll;
  }

  @override
  Widget build(BuildContext context) {
    final bool blinkOn =
        !widget.focused || _blink.progress.value < 0.52 || _editingValue.hasComposing;
    return PointerRegion(
      focusable: false,
      cursor: PlatformCursor.text,
      onPointerDown: (PointerEvent e) => handlePointerDown(
        e.localPosition.dx,
        extendSelection: (e.modifiers & kModifierShift) != 0,
      ),
      onPointerMove: (PointerEvent e) => handlePointerMove(e.localPosition.dx),
      onPointerUp: (_) => handlePointerUp(),
      child: _EditableTextCanvas(
        editingValue: _editingValue,
        focused: widget.focused,
        caretVisible: widget.focused && blinkOn,
        style: widget.style,
        placeholder: widget.placeholder,
        placeholderColor:
            widget.placeholderColor ?? widget.style.color.withAlpha(0.5),
        cursorColor: widget.cursorColor,
        selectionColor: widget.selectionColor,
        composingUnderlineColor:
            widget.composingUnderlineColor ?? widget.cursorColor,
        height: widget.height,
        scrollX: _scrollX,
        onLayoutMetrics: (double caretX, double viewW) =>
            _updateScrollForCaret(caretX, viewW),
        onCaretRect: (Rect globalRect) {
          if (widget.focused) {
            _connection?.setCaretRect(globalRect);
          }
        },
      ),
    );
  }
}

double _measurePrefix(String text, int offset, TextStyle style) {
  final int clamped = offset.clamp(0, text.length);
  if (clamped == 0) return 0;
  return TextLayoutCache.instance
      .shape(
        text: text.substring(0, clamped),
        style: style,
        maxWidth: 1e9,
        softWrap: false,
      )
      .width;
}

class _EditableTextCanvas extends Widget {
  const _EditableTextCanvas({
    required this.editingValue,
    required this.focused,
    required this.caretVisible,
    required this.style,
    required this.placeholder,
    required this.placeholderColor,
    required this.cursorColor,
    required this.selectionColor,
    required this.composingUnderlineColor,
    required this.height,
    required this.scrollX,
    required this.onLayoutMetrics,
    required this.onCaretRect,
  });

  final TextEditingValue editingValue;
  final bool focused;
  final bool caretVisible;
  final TextStyle style;
  final String placeholder;
  final Color placeholderColor;
  final Color cursorColor;
  final Color selectionColor;
  final Color composingUnderlineColor;
  final double height;
  final double scrollX;
  final void Function(double caretX, double viewW) onLayoutMetrics;
  final void Function(Rect globalCaretRect) onCaretRect;

  @override
  Node createNode() => _EditableTextCanvasNode(this);
}

class _EditableTextCanvasNode extends Node {
  _EditableTextCanvasNode(_EditableTextCanvas widget) : super(widget);

  _EditableTextCanvas get _widget => widget as _EditableTextCanvas;

  @override
  void layout(BoxConstraints constraints) {
    final double w = constraints.hasBoundedWidth ? constraints.maxWidth : 180;
    size = constraints.constrain(Size(w, _widget.height));
    final TextEditingValue v = _widget.editingValue;
    final double caretX = _measurePrefix(v.text, v.selection.end, _widget.style);
    _widget.onLayoutMetrics(caretX, size.width);
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final _EditableTextCanvas w = _widget;
    final TextEditingValue v = w.editingValue;
    final Rect bounds = Rect.fromLTWH(
      origin.dx,
      origin.dy,
      size.width,
      size.height,
    );
    final ClipInfo localClip = clip.intersect(bounds, 0);
    if (localClip.isEmpty) return;

    final double scrollX = w.scrollX;
    final String text = v.text;
    final bool isEmpty = text.isEmpty;
    final TextStyle displayStyle = isEmpty
        ? w.style.copyWith(color: w.placeholderColor)
        : w.style;
    final String displayText = isEmpty ? w.placeholder : text;
    final NativeTextLayout layout = TextLayoutCache.instance.shape(
      text: displayText,
      style: displayStyle,
      maxWidth: 1e9,
      softWrap: false,
    );

    final double textTop = origin.dy + (size.height - layout.height) * 0.5;
    final double textOriginX = origin.dx - (isEmpty ? 0 : scrollX);

    // 1. Selection highlight
    if (w.focused && !isEmpty && !v.selection.isCollapsed) {
      final TextRange sel = v.selection.clamp(text.length);
      final double x0 = _measurePrefix(text, sel.min, w.style);
      final double x1 = _measurePrefix(text, sel.max, w.style);
      final double selH = math.min(size.height, layout.height + 2);
      final double selTop = origin.dy + (size.height - selH) * 0.5;
      scene.addBox(
        rect: Rect.fromLTWH(
          textOriginX + x0,
          selTop,
          math.max(2.0, x1 - x0),
          selH,
        ),
        fillTop: w.selectionColor,
        fillBottom: w.selectionColor,
        radius: BorderRadius.circular(3),
        clip: localClip,
      );
    }

    // 2. Text glyphs (exact quarter-subpixel quantization matching TextNode)
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (atlas != null && displayText.isNotEmpty) {
      final double dpr = activeDevicePixelRatio;
      final Color textColor = displayStyle.color;
      for (final ShapedGlyph glyph in layout.glyphs) {
        final double deviceX = (textOriginX + glyph.x) * dpr;
        final double deviceBaseline = (textTop + glyph.baselineY) * dpr;
        int pixelX = deviceX.floor();
        int pixelBaseline = deviceBaseline.floor();
        int subX = ((deviceX - pixelX) * 4).round();
        int subY = ((deviceBaseline - pixelBaseline) * 4).round();
        if (subX == 4) {
          pixelX += 1;
          subX = 0;
        }
        if (subY == 4) {
          pixelBaseline += 1;
          subY = 0;
        }
        final GlyphPlacement place = atlas.resolve(
          glyph.fontId,
          glyph.glyphId,
          dpr,
          subpixelX: subX / 4,
          subpixelY: subY / 4,
        );
        if (place.isEmpty) continue;
        scene.addSprite(
          rect: Rect.fromLTWH(
            pixelX / dpr + place.left,
            pixelBaseline / dpr + place.top,
            math.max(0, place.width),
            math.max(0, place.height),
          ),
          u0: place.u0,
          v0: place.v0,
          u1: place.u1,
          v1: place.v1,
          color: textColor,
          clip: localClip,
        );
      }
    }

    // 3. IME composing underline (marked text range)
    double compStartX = 0;
    double compWidth = 1.5;
    if (w.focused && v.hasComposing && !isEmpty) {
      final TextRange comp = v.composing.clamp(text.length);
      compStartX = _measurePrefix(text, comp.min, w.style);
      final double compEndX = _measurePrefix(text, comp.max, w.style);
      compWidth = math.max(4.0, compEndX - compStartX);
      final double lineY = math.min(
        origin.dy + size.height - 2.0,
        textTop + layout.height - 0.5,
      );
      scene.addBox(
        rect: Rect.fromLTWH(
          textOriginX + compStartX,
          lineY,
          compWidth,
          1.5,
        ),
        fillTop: w.composingUnderlineColor.withAlpha(0.55),
        fillBottom: w.composingUnderlineColor.withAlpha(0.55),
        radius: BorderRadius.circular(0.75),
        clip: localClip,
      );
      // Highlight active marked clause sub-selection if present
      if (!v.selection.isCollapsed) {
        final TextRange sel = v.selection.clamp(text.length);
        final double sx0 = _measurePrefix(text, sel.min, w.style);
        final double sx1 = _measurePrefix(text, sel.max, w.style);
        scene.addBox(
          rect: Rect.fromLTWH(
            textOriginX + sx0,
            lineY - 0.4,
            math.max(2.0, sx1 - sx0),
            2.2,
          ),
          fillTop: w.composingUnderlineColor,
          fillBottom: w.composingUnderlineColor,
          radius: BorderRadius.circular(1.0),
          clip: localClip,
        );
      }
    }

    // 4. Blinking caret
    final double caretLocalX = isEmpty
        ? 0.0
        : _measurePrefix(text, v.selection.end, w.style) - scrollX;
    if (w.focused && w.caretVisible && v.selection.isCollapsed) {
      final double caretH = math.min(size.height - 2.0, w.style.fontSize + 4.0);
      final double caretTop = origin.dy + (size.height - caretH) * 0.5;
      final double cx = (origin.dx + caretLocalX).clamp(
        origin.dx,
        origin.dx + math.max(0.0, size.width - 1.5),
      );
      scene.addBox(
        rect: Rect.fromLTWH(cx, caretTop, 1.5, caretH),
        fillTop: w.cursorColor,
        fillBottom: w.cursorColor,
        radius: BorderRadius.circular(0.75),
        clip: localClip,
      );
    }

    // 5. Report window-space caret / composing rect to the OS IME so candidate
    //    popups anchor directly underneath the live composing text.
    if (w.focused) {
      final double anchorLocalX = v.hasComposing
          ? (compStartX - scrollX).clamp(0.0, size.width)
          : caretLocalX.clamp(0.0, size.width);
      w.onCaretRect(
        Rect.fromLTWH(
          origin.dx + anchorLocalX,
          origin.dy,
          v.hasComposing ? compWidth : 1.5,
          size.height,
        ),
      );
    }
  }
}
