import 'package:shared_preferences/shared_preferences.dart';

/// Історія пошукових запитів у SharedPreferences.
///
/// Новий запит додається на початок, порожні рядки ігноруються,
/// повторний запит не дублюється, а піднімається вгору.
/// Зберігається не більше [maxItems] записів.
class SearchHistoryService {
  static const String storageKey = 'search_history';
  static const int maxItems = 10;

  final SharedPreferences _prefs;

  SearchHistoryService(this._prefs);

  static Future<SearchHistoryService> create() async =>
      SearchHistoryService(await SharedPreferences.getInstance());

  /// Усі запити, від найновішого до найстарішого.
  List<String> getAll() =>
      List.unmodifiable(_prefs.getStringList(storageKey) ?? const <String>[]);

  Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    final items = [...getAll()]
      ..remove(q)
      ..insert(0, q);
    if (items.length > maxItems) {
      items.removeRange(maxItems, items.length);
    }
    await _prefs.setStringList(storageKey, items);
  }

  Future<void> remove(String query) async {
    final items = [...getAll()]..remove(query);
    await _prefs.setStringList(storageKey, items);
  }

  Future<void> clear() async {
    await _prefs.remove(storageKey);
  }
}
