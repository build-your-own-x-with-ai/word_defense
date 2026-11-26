import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProgressStore {
  ProgressStore._();

  static final instance = ProgressStore._();

  SharedPreferences? _prefs;
  String lastEdition = '';
  final speed = <String, int>{};
  final best = <String, int>{};

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    lastEdition = _prefs!.getString('wd-last-ed') ?? '';
    final raw = _prefs!.getString('wd-progress');
    if (raw == null) return;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final speedJson = json['speed'];
    if (speedJson is Map) {
      speedJson.forEach((key, value) {
        if (value is num) speed['$key'] = value.toInt();
      });
    }
    final bestJson = json['best'];
    if (bestJson is Map) {
      bestJson.forEach((key, value) {
        if (value is num) best['$key'] = value.toInt();
      });
    }
  }

  Future<void> _store() async {
    await _prefs?.setString(
      'wd-progress',
      jsonEncode({'speed': speed, 'best': best}),
    );
  }

  int speedOf(String editionId) => speed[editionId] ?? 0;

  Future<void> setSpeed(String editionId, int value) async {
    speed[editionId] = value;
    await _store();
  }

  Future<void> setLastEdition(String editionId) async {
    lastEdition = editionId;
    await _prefs?.setString('wd-last-ed', editionId);
  }

  String _bestKey(String editionId, String bookId, String levelId) =>
      '$editionId|$bookId|$levelId';

  int starsOf(String editionId, String bookId, String levelId) =>
      best[_bestKey(editionId, bookId, levelId)] ?? 0;

  Future<void> setStars(
    String editionId,
    String bookId,
    String levelId,
    int stars,
  ) async {
    final key = _bestKey(editionId, bookId, levelId);
    if (stars <= (best[key] ?? 0)) return;
    best[key] = stars;
    await _store();
  }
}
