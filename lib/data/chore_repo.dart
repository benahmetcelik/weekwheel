import 'dart:convert';

import 'package:app_core/app_core.dart';

import '../domain/chore.dart';

const kFreeChores = 5;

/// Local JSON storage for chores (shared_preferences via app-core Storage).
class ChoreRepo {
  ChoreRepo(this._st) {
    _chores = [
      for (final s in _st.getList(_k))
        ?Chore.fromJson(_decode(s))
    ];
  }
  static const _k = 'ww.chores';
  final Storage _st;
  late List<Chore> _chores;

  static Object? _decode(String s) {
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  List<Chore> get all => List.unmodifiable(_chores);

  Future<void> _save() => _st.setList(_k, [for (final c in _chores) jsonEncode(c.toJson())]);

  Future<void> upsert(Chore c) async {
    final i = _chores.indexWhere((e) => e.id == c.id);
    if (i >= 0) {
      _chores[i] = c;
    } else {
      _chores.add(c);
    }
    await _save();
  }

  Future<void> delete(String id) async {
    _chores.removeWhere((c) => c.id == id);
    await _save();
  }

  Future<void> replaceAll(List<Chore> list) async {
    _chores = [...list];
    await _save();
  }
}
