import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/units.dart';
import 'project.dart';

/// Estado y persistencia local. En la Fase 7 se sincroniza con Supabase.
class AppStore extends ChangeNotifier {
  AppStore(this._prefs) {
    final raw = _prefs.getString('projects');
    if (raw != null) {
      _items = (jsonDecode(raw) as List)
          .map((e) => Project.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    unit = _prefs.getString('unit') == 'mm' ? Unit.mm : Unit.cm;
  }

  final SharedPreferences _prefs;
  List<Project> _items = [];
  Unit unit = Unit.cm;
  int _seq = 0;

  List<Project> get projects => _sorted(false);
  List<Project> get templates => _sorted(true);
  List<Project> _sorted(bool tpl) =>
      _items.where((p) => p.isTemplate == tpl).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  Future<void> add(Project p) => _commit([..._items, p]);
  Future<void> update(Project p) => _commit([
  for (final x in _items)
    if (x.id == p.id) p else x]);
  Future<void> rename(Project p, String name) => _commit(
      [for (final x in _items) x.id == p.id ? x.copyWith(name: name) : x]);
  Future<void> duplicate(Project p) =>
      add(p.copyWith(id: newId(), name: '${p.name} (copia)'));
  Future<void> saveAsTemplate(Project p) =>
      add(p.copyWith(id: newId(), isTemplate: true));
  Future<void> remove(Project p) =>
      _commit(_items.where((x) => x.id != p.id).toList());

  Future<void> setUnit(Unit u) async {
    unit = u;
    notifyListeners();
    await _prefs.setString('unit', u.name);
  }

  Future<void> _commit(List<Project> next) async {
    _items = next;
    notifyListeners();
    await _prefs.setString(
        'projects', jsonEncode([for (final p in _items) p.toJson()]));
  }
}
