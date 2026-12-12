import 'dart:math' as math;

/// İfade ayrıştırma / hesaplama hatası (mesajlar Türkçe).
class ExpressionException implements Exception {
  final String message;
  final int position;
  const ExpressionException(this.message, [this.position = -1]);
  @override
  String toString() => position >= 0 ? '$message (konum ${position + 1})' : message;
}

/// Derlenmiş ifade ağacı düğümü.
abstract class ExprNode {
  double eval(Map<String, double> vars);
}

class _Num extends ExprNode {
  final double v;
  _Num(this.v);
  @override
  double eval(Map<String, double> vars) => v;
}

class _Var extends ExprNode {
  final String name;
  final int pos;
  _Var(this.name, this.pos);
  @override
  double eval(Map<String, double> vars) {
    final v = vars[name];
    if (v == null) {
      throw ExpressionException('Tanımsız değişken: $name', pos);
    }
    return v;
  }
}

class _Unary extends ExprNode {
  final String op;
  final ExprNode a;
  _Unary(this.op, this.a);
  @override
  double eval(Map<String, double> vars) {
    final x = a.eval(vars);
    return op == '-' ? -x : x;
  }
}

class _Binary extends ExprNode {
  final String op;
  final ExprNode a;
  final ExprNode b;
  final int pos;
  _Binary(this.op, this.a, this.b, this.pos);
  @override
  double eval(Map<String, double> vars) {
    final x = a.eval(vars);
    final y = b.eval(vars);
    switch (op) {
      case '+':
        return x + y;
      case '-':
        return x - y;
      case '*':
        return x * y;
      case '/':
        if (y == 0) throw ExpressionException('Sıfıra bölme', pos);
        return x / y;
      case '%':
        if (y == 0) throw ExpressionException('Sıfıra bölme', pos);
        return x % y;
      case '^':
        return math.pow(x, y).toDouble();
    }
    throw ExpressionException('Bilinmeyen işlem: $op', pos);
  }
}

class _Call extends ExprNode {
  final String name;
  final List<ExprNode> args;
  final int pos;
  _Call(this.name, this.args, this.pos);

  double _one(Map<String, double> vars) {
    if (args.length != 1) {
      throw ExpressionException('$name tek bağımsız değişken alır', pos);
    }
    return args[0].eval(vars);
  }

  @override
  double eval(Map<String, double> vars) {
    if (name == 'min' || name == 'max') {
      if (args.isEmpty) throw ExpressionException('$name en az bir değer alır', pos);
      var r = args[0].eval(vars);
      for (var i = 1; i < args.length; i++) {
        final v = args[i].eval(vars);
        r = name == 'min' ? math.min(r, v) : math.max(r, v);
      }
      return r;
    }
    if (name == 'pow') {
      if (args.length != 2) throw ExpressionException('pow iki değer alır', pos);
      return math.pow(args[0].eval(vars), args[1].eval(vars)).toDouble();
    }
    final x = _one(vars);
    switch (name) {
      case 'sqrt':
        if (x < 0) throw ExpressionException('Negatif sayının karekökü alınamaz', pos);
        return math.sqrt(x);
      case 'cbrt':
        return x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();
      case 'abs':
        return x.abs();
      case 'ln':
        if (x <= 0) throw ExpressionException('ln yalnızca pozitif sayılar için tanımlıdır', pos);
        return math.log(x);
      case 'log':
        if (x <= 0) throw ExpressionException('log yalnızca pozitif sayılar için tanımlıdır', pos);
        return math.log(x) / math.ln10;
      case 'log2':
        if (x <= 0) throw ExpressionException('log2 yalnızca pozitif sayılar için tanımlıdır', pos);
        return math.log(x) / math.ln2;
      case 'exp':
        return math.exp(x);
      case 'sin':
        return math.sin(x);
      case 'cos':
        return math.cos(x);
      case 'tan':
        return math.tan(x);
      case 'asin':
        return math.asin(x);
      case 'acos':
        return math.acos(x);
      case 'atan':
        return math.atan(x);
      case 'floor':
        return x.floorToDouble();
      case 'ceil':
        return x.ceilToDouble();
      case 'round':
        return x.roundToDouble();
    }
    throw ExpressionException('Bilinmeyen fonksiyon: $name', pos);
  }
}

/// Desteklenen fonksiyon adları (arayüzde yardım için).
const List<String> kExpressionFunctions = [
  'sqrt', 'cbrt', 'abs', 'ln', 'log', 'log2', 'exp', 'sin', 'cos', 'tan',
  'asin', 'acos', 'atan', 'floor', 'ceil', 'round', 'min', 'max', 'pow',
];

const Map<String, double> _constants = {
  'pi': math.pi,
  'π': math.pi,
  'e': math.e,
};

enum _T { number, ident, op, lparen, rparen, comma, end }

class _Tok {
  final _T type;
  final String text;
  final double value;
  final int pos;
  _Tok(this.type, this.text, this.pos, [this.value = 0]);
}

/// Matematiksel ifade: + - * / % ^ ( ), sabitler (pi, e), fonksiyonlar ve değişkenler.
///
/// Örnek: `Expression.parse('0.000127*92^((36-x)/39)').evaluate({'x': 10})`
class Expression {
  final String source;
  final ExprNode _root;
  final Set<String> variables;

  Expression._(this.source, this._root, this.variables);

  /// İfadeyi ayrıştırır. [allowedVariables] verilirse yalnızca bu değişkenlere izin verilir.
  static Expression parse(String source, {Set<String>? allowedVariables}) {
    final p = _Parser(source, allowedVariables);
    final node = p.parse();
    return Expression._(source, node, p.usedVariables);
  }

  /// Ayrıştırıp sabit değerini hesaplar (değişken içermemeli).
  static double evaluateConstant(String source) => parse(source, allowedVariables: const {}).evaluate();

  double evaluate([Map<String, double> vars = const {}]) => _root.eval(vars);
}

class _Parser {
  final String src;
  final Set<String>? allowed;
  final Set<String> usedVariables = {};
  late final List<_Tok> _toks;
  int _i = 0;

  _Parser(this.src, this.allowed) {
    _toks = _tokenize();
  }

  static bool _isDigit(int c) => c >= 48 && c <= 57;
  static bool _isIdentStart(String ch) => RegExp(r'[A-Za-z_π]').hasMatch(ch);
  static bool _isIdentPart(String ch) => RegExp(r'[A-Za-z_0-9π]').hasMatch(ch);

  List<_Tok> _tokenize() {
    final out = <_Tok>[];
    var i = 0;
    final s = src;
    while (i < s.length) {
      final ch = s[i];
      final c = s.codeUnitAt(i);
      if (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r') {
        i++;
        continue;
      }
      if (_isDigit(c) || (ch == '.' && i + 1 < s.length && _isDigit(s.codeUnitAt(i + 1)))) {
        final start = i;
        while (i < s.length && (_isDigit(s.codeUnitAt(i)) || s[i] == '.')) {
          i++;
        }
        if (i < s.length && (s[i] == 'e' || s[i] == 'E')) {
          var j = i + 1;
          if (j < s.length && (s[j] == '+' || s[j] == '-')) j++;
          if (j < s.length && _isDigit(s.codeUnitAt(j))) {
            i = j;
            while (i < s.length && _isDigit(s.codeUnitAt(i))) {
              i++;
            }
          }
        }
        final text = s.substring(start, i);
        final v = double.tryParse(text);
        if (v == null) throw ExpressionException('Geçersiz sayı: $text', start);
        out.add(_Tok(_T.number, text, start, v));
        continue;
      }
      if (_isIdentStart(ch)) {
        final start = i;
        while (i < s.length && _isIdentPart(s[i])) {
          i++;
        }
        out.add(_Tok(_T.ident, s.substring(start, i), start));
        continue;
      }
      switch (ch) {
        case '+':
        case '-':
        case '*':
        case '/':
        case '%':
        case '^':
          out.add(_Tok(_T.op, ch, i));
          break;
        case '×':
          out.add(_Tok(_T.op, '*', i));
          break;
        case '÷':
          out.add(_Tok(_T.op, '/', i));
          break;
        case '−':
          out.add(_Tok(_T.op, '-', i));
          break;
        case '(':
          out.add(_Tok(_T.lparen, ch, i));
          break;
        case ')':
          out.add(_Tok(_T.rparen, ch, i));
          break;
        case ',':
        case ';':
          out.add(_Tok(_T.comma, ch, i));
          break;
        default:
          throw ExpressionException('Beklenmeyen karakter: "$ch"', i);
      }
      i++;
    }
    out.add(_Tok(_T.end, '', s.length));
    return out;
  }

  _Tok get _peek => _toks[_i];
  _Tok _next() => _toks[_i++];

  ExprNode parse() {
    if (_peek.type == _T.end) throw const ExpressionException('İfade boş');
    final n = _expr();
    if (_peek.type != _T.end) {
      throw ExpressionException('Fazladan ifade: "${_peek.text}"', _peek.pos);
    }
    return n;
  }

  // expr := term (('+'|'-') term)*
  ExprNode _expr() {
    var left = _term();
    while (_peek.type == _T.op && (_peek.text == '+' || _peek.text == '-')) {
      final t = _next();
      left = _Binary(t.text, left, _term(), t.pos);
    }
    return left;
  }

  // term := unary (('*'|'/'|'%') unary | implicit-mult)*
  ExprNode _term() {
    var left = _unary();
    while (true) {
      final t = _peek;
      if (t.type == _T.op && (t.text == '*' || t.text == '/' || t.text == '%')) {
        _next();
        left = _Binary(t.text, left, _unary(), t.pos);
      } else if (t.type == _T.lparen || t.type == _T.ident) {
        // örtük çarpma: 2pi, 3(4+1)
        left = _Binary('*', left, _unary(), t.pos);
      } else {
        break;
      }
    }
    return left;
  }

  // unary := ('-'|'+') unary | power
  ExprNode _unary() {
    final t = _peek;
    if (t.type == _T.op && (t.text == '-' || t.text == '+')) {
      _next();
      return _Unary(t.text, _unary());
    }
    return _power();
  }

  // power := primary ('^' unary)?   (sağdan birleşimli; -2^2 = -4)
  ExprNode _power() {
    final base = _primary();
    if (_peek.type == _T.op && _peek.text == '^') {
      final t = _next();
      return _Binary('^', base, _unary(), t.pos);
    }
    return base;
  }

  ExprNode _primary() {
    final t = _next();
    switch (t.type) {
      case _T.number:
        return _Num(t.value);
      case _T.lparen:
        {
          final n = _expr();
          if (_peek.type != _T.rparen) throw ExpressionException('Kapanış parantezi eksik', _peek.pos);
          _next();
          return n;
        }
      case _T.ident:
        return _ident(t);
      case _T.end:
        throw ExpressionException('İfade eksik', t.pos);
      default:
        throw ExpressionException('Beklenmeyen simge: "${t.text}"', t.pos);
    }
  }

  ExprNode _ident(_Tok t) {
        final name = t.text;
        if (_peek.type == _T.lparen) {
          _next();
          final args = <ExprNode>[];
          if (_peek.type != _T.rparen) {
            args.add(_expr());
            while (_peek.type == _T.comma) {
              _next();
              args.add(_expr());
            }
          }
          if (_peek.type != _T.rparen) throw ExpressionException('Kapanış parantezi eksik', _peek.pos);
          _next();
          if (!kExpressionFunctions.contains(name)) {
            throw ExpressionException('Bilinmeyen fonksiyon: $name', t.pos);
          }
          return _Call(name, args, t.pos);
        }
        final c = _constants[name];
        if (c != null) return _Num(c);
        if (allowed != null && !allowed!.contains(name)) {
          throw ExpressionException('Bilinmeyen ad: $name', t.pos);
        }
        usedVariables.add(name);
        return _Var(name, t.pos);
  }
}
