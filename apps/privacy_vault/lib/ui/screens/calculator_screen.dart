import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/app_config.dart';
import '../app.dart';
import '../theme.dart';

/// Calculator disguise lock screen, ported from CalcSafe mobile.
///
/// It is a fully working calculator. Typing the vault PIN (4–8 digits) and
/// pressing "=" (or long-pressing it, per settings) unlocks — the PIN check
/// runs in the background while the calculator behaves normally, and a wrong
/// PIN is indistinguishable from an ordinary calculation.
///
/// Long-pressing CLR for ~1.5 s opens the password / recovery screen.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.onShowPassword});
  final VoidCallback onShowPassword;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> with SingleTickerProviderStateMixin {
  String _expression = '';
  String _result = '';
  bool _checking = false;
  final Set<String> _failedCandidates = {}; // don't re-run Argon2 on repeats
  late final AnimationController _cursor =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 530))..repeat(reverse: true);
  final _focus = FocusNode();
  Timer? _clrHold;

  @override
  void dispose() {
    _cursor.dispose();
    _focus.dispose();
    _clrHold?.cancel();
    super.dispose();
  }

  // ───────────────────────────── input

  void _set(void Function() f) => setState(() {
        f();
        _result = '';
      });

  void _digit(String d) => _set(() => _expression += d);

  void _op(String op) => _set(() {
        if (_expression.isNotEmpty) _expression += op;
      });

  void _decimal() => _set(() {
        final last = _expression.split(RegExp(r'[+\-×÷^−]')).last;
        if (!last.contains('.')) _expression += '.';
      });

  void _clear() => setState(() {
        _expression = '';
        _result = '';
      });

  void _delete() => _set(() {
        if (_expression.isNotEmpty) _expression = _expression.substring(0, _expression.length - 1);
      });

  void _parens() => _set(() {
        final open = '('.allMatches(_expression).length;
        final close = ')'.allMatches(_expression).length;
        _expression += open <= close ? '(' : ')';
      });

  void _equals({required bool long}) {
    final scope = AppScope.of(context);
    final wantLong = scope.config.equalsMode == EqualsMode.longPress;
    final expr = _expression;
    // Ordinary calculation first — the screen must always behave normally.
    setState(() => _result = _evaluate(expr));
    if (long != wantLong) return;
    final pinShaped = RegExp(r'^\d{4,8}$').hasMatch(expr);
    if (!pinShaped || _checking || _failedCandidates.contains(expr)) return;
    if (scope.config.throttleRemaining > Duration.zero) return; // silently
    _tryPin(expr);
  }

  Future<void> _tryPin(String pin) async {
    final session = AppScope.of(context).session;
    _checking = true;
    try {
      final ok = await session.unlockWithPin(pin);
      if (ok) {
        _failedCandidates.clear();
        if (mounted) _clear();
      } else {
        _failedCandidates.add(pin);
      }
    } catch (_) {
      _failedCandidates.add(pin);
    } finally {
      _checking = false;
    }
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final ch = e.character;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter || ch == '=') {
      _equals(long: HardwareKeyboard.instance.isShiftPressed);
    } else if (k == LogicalKeyboardKey.backspace) {
      _delete();
    } else if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.delete) {
      _clear();
    } else if (ch != null && RegExp(r'^[0-9]$').hasMatch(ch)) {
      _digit(ch);
    } else if (ch == '.' || ch == ',') {
      _decimal();
    } else if (ch == '+') {
      _op('+');
    } else if (ch == '-') {
      _op('−');
    } else if (ch == '*' || ch == 'x') {
      _op('×');
    } else if (ch == '/') {
      _op('÷');
    } else if (ch == '^') {
      _op('^');
    } else if (ch == '(' || ch == ')') {
      _parens();
    } else if (ch == '!') {
      _set(() => _expression += '!');
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ───────────────────────────── evaluation (same grammar as mobile)

  String _evaluate(String expr) {
    if (expr.isEmpty) return '';
    try {
      var s = expr.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');
      s = s.replaceAllMapped(RegExp(r'√\(([^)]+)\)'), (m) => math.sqrt(_Parser(m[1]!).parse()).toString());
      s = s.replaceAllMapped(RegExp(r'(\d+)!'), (m) {
        final n = int.parse(m[1]!);
        if (n > 170) return 'Infinity';
        var f = 1.0;
        for (var i = 2; i <= n; i++) {
          f *= i;
        }
        return f.toString();
      });
      final r = _Parser(s).parse();
      if (r.isNaN || r.isInfinite) return 'Error';
      if (r == r.roundToDouble() && r.abs() < 1e15) return r.toInt().toString();
      return r.toStringAsFixed(8).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    } catch (_) {
      return 'Error';
    }
  }

  // ───────────────────────────── build

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final style = CalcStyle.byName(scope.config.calculatorStyle);
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Calculator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w400)),
        ),
        body: Column(children: [
          Expanded(flex: 4, child: _display(cs)),
          Expanded(flex: 6, child: _keypad(cs, style)),
        ]),
      ),
    );
  }

  Widget _display(ColorScheme cs) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        color: cs.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Flexible(
                child: Text(_expression,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(color: cs.onSurface, fontSize: 36, fontWeight: FontWeight.w300)),
              ),
              FadeTransition(
                opacity: _cursor,
                child: Text('|', style: TextStyle(color: cs.primary, fontSize: 36, fontWeight: FontWeight.w300)),
              ),
            ]),
            const SizedBox(height: 12),
            Text(_result,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: cs.onSurface.withAlpha(153), fontSize: 28, fontWeight: FontWeight.w300)),
          ],
        ),
      );

  Widget _keypad(ColorScheme cs, CalcStyle style) => Row(children: [
        Expanded(
          flex: 3,
          child: Container(
            color: cs.surfaceContainerHighest,
            child: Column(children: [
              for (final row in const [
                ['7', '8', '9'],
                ['4', '5', '6'],
                ['1', '2', '3'],
                ['0', '.', '=']
              ])
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final l in row) Expanded(child: _numKey(l, cs, style))],
                  ),
                ),
            ]),
          ),
        ),
        Expanded(
          flex: 1,
          child: Container(
            color: style.operatorBg,
            child: Column(children: [
              _opKey('CLR', onTap: _clear, onHoldStart: _startClrHold, onHoldEnd: _cancelClrHold),
              _opKey('DEL', onTap: _delete),
              _opKey('÷', alt: '√', onTap: () => _op('÷'), onLong: () => _set(() => _expression += '√(')),
              _opKey('×', alt: '^', onTap: () => _op('×'), onLong: () => _op('^')),
              _opKey('−', alt: '!', onTap: () => _op('−'), onLong: () => _set(() => _expression += '!')),
              _opKey('+', alt: '()', onTap: () => _op('+'), onLong: _parens),
            ]),
          ),
        ),
      ]);

  void _startClrHold() {
    _clrHold?.cancel();
    _clrHold = Timer(const Duration(milliseconds: 1500), () {
      _clear();
      widget.onShowPassword();
    });
  }

  void _cancelClrHold() => _clrHold?.cancel();

  Widget _numKey(String label, ColorScheme cs, CalcStyle style) {
    final isEq = label == '=';
    return Material(
      color: isEq ? style.equalsBg : Colors.transparent,
      child: InkWell(
        splashColor: style.equalsBg.withAlpha(40),
        onTap: () {
          _focus.requestFocus();
          if (isEq) {
            _equals(long: false);
          } else if (label == '.') {
            _decimal();
          } else {
            _digit(label);
          }
        },
        onLongPress: isEq ? () => _equals(long: true) : null,
        child: Center(
          child: Text(label,
              style: TextStyle(
                  color: isEq ? style.equalsText : cs.onSurface, fontSize: 28, fontWeight: FontWeight.w400)),
        ),
      ),
    );
  }

  Widget _opKey(String label,
      {String? alt, required VoidCallback onTap, VoidCallback? onLong, VoidCallback? onHoldStart, VoidCallback? onHoldEnd}) {
    const text = TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700);
    return Expanded(
      child: Listener(
        onPointerDown: onHoldStart == null ? null : (_) => onHoldStart(),
        onPointerUp: onHoldEnd == null ? null : (_) => onHoldEnd(),
        onPointerCancel: onHoldEnd == null ? null : (_) => onHoldEnd(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            splashColor: Colors.white24,
            onTap: () {
              _focus.requestFocus();
              onTap();
            },
            onLongPress: onLong,
            child: Stack(children: [
              Center(child: Text(label, style: text)),
              if (alt != null)
                Positioned(
                  top: 6,
                  right: 10,
                  child: Text(alt, style: TextStyle(color: Colors.white.withAlpha(120), fontSize: 11)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Recursive-descent parser for + − × ÷ ^ and parentheses (mobile grammar).
class _Parser {
  _Parser(this.src);
  final String src;
  int pos = 0;

  double parse() => _addSub();

  double _addSub() {
    var left = _mulDiv();
    while (pos < src.length) {
      final c = src[pos];
      if (c == '+') {
        pos++;
        left += _mulDiv();
      } else if (c == '-') {
        pos++;
        left -= _mulDiv();
      } else {
        break;
      }
    }
    return left;
  }

  double _mulDiv() {
    var left = _pow();
    while (pos < src.length) {
      final c = src[pos];
      if (c == '*') {
        pos++;
        left *= _pow();
      } else if (c == '/') {
        pos++;
        left /= _pow();
      } else {
        break;
      }
    }
    return left;
  }

  double _pow() {
    final base = _unary();
    if (pos < src.length && src[pos] == '^') {
      pos++;
      return math.pow(base, _pow()).toDouble();
    }
    return base;
  }

  double _unary() {
    if (pos < src.length && src[pos] == '-') {
      pos++;
      return -_atom();
    }
    return _atom();
  }

  double _atom() {
    if (pos < src.length && src[pos] == '(') {
      pos++;
      final v = _addSub();
      if (pos < src.length && src[pos] == ')') pos++;
      return v;
    }
    final m = RegExp(r'^(\d+\.?\d*(e[+-]?\d+)?|Infinity)').matchAsPrefix(src.substring(pos));
    if (m == null) return 0;
    pos += m[0]!.length;
    return double.parse(m[0]!);
  }
}
