import 'dart:async';
class LogService {
  static final LogService instance = LogService._();
  LogService._();
  final _controller = StreamController<String>.broadcast();
  final List<String> _logs = [];
  Stream<String> get stream => _controller.stream;
  List<String> get logs => List.unmodifiable(_logs);
  void add(String raw) {
    final clean = _masquer(raw);
    final line = '[${DateTime.now().toIso8601String().substring(11, 19)}] $clean';
    if (_logs.length > 200) _logs.removeAt(0);
    _logs.add(line);
    _controller.add(line);
  }
  void clear() { _logs.clear(); _controller.add('--- effacé ---'); }
  String _masquer(String s) {
    var r = s;
    r = r.replaceAll(RegExp(r'KC-[A-Z0-9]{4,}'), 'KC-***');
    r = r.replaceAll(RegExp(r'[a-z0-9-]+\.[a-z]+\.[a-z]{2,}'), 'proxy ***');
    r = r.replaceAll(RegExp(r'\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b'), '***.***.***.***');
    r = r.replaceAll(RegExp(r':\d{2,5}\b'), ':***');
    r = r.replaceAll(RegExp(r'eyJ[A-Za-z0-9._-]{10,}'), 'jwt: ***');
    r = r.replaceAll(RegExp(r'SHA256:[A-Za-z0-9+/=]+'), 'SHA256:***');
    r = r.replaceAll(RegExp(r'(password|passwd|pwd)[^\n]*', caseSensitive: false), 'password: ***');
    return r;
  }
}
