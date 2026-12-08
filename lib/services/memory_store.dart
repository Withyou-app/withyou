import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backend/cloud_kv.dart';
import 'backend/supabase_service.dart';

/// AI가 '나에 대해 기억하는' 개인 메모리(사실·선호).
///
/// 대화 종료 시 AI가 핵심 사실을 자동 추출해 쌓고, 사용자가 직접 추가·삭제할 수
/// 있다. 다음 대화의 시스템 프롬프트에 주입돼 AI가 사용자를 '기억'한다.
class MemoryItem {
  const MemoryItem(
      {required this.text, required this.createdAt, this.persona = ''});
  final String text;
  final String createdAt;
  final String persona; // 어떤 페르소나와의 대화에서 생겼는지(표시용, 선택)

  Map<String, dynamic> toJson() => {
        'text': text,
        'at': createdAt,
        if (persona.isNotEmpty) 'persona': persona,
      };
  factory MemoryItem.fromJson(Map<String, dynamic> j) => MemoryItem(
        text: j['text'] as String? ?? '',
        createdAt: j['at'] as String? ?? '',
        persona: j['persona'] as String? ?? '',
      );
}

class MemoryStore extends ChangeNotifier {
  MemoryStore._();
  static final MemoryStore instance = MemoryStore._();

  static const _kMemories = 'user_memories';

  SharedPreferences? _prefs;
  final List<MemoryItem> _items = [];

  List<MemoryItem> get items => List.unmodifiable(_items);

  /// 프롬프트 주입용 — 저장된 메모리 텍스트들.
  List<String> get texts => _items.map((e) => e.text).toList();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_kMemories);
    if (raw != null && raw.isNotEmpty) _decode(jsonDecode(raw) as List);
    final remote = await CloudKV.get(_kMemories);
    if (remote is List) {
      _items.clear();
      _decode(remote);
    }
  }

  void _decode(List list) {
    _items
      ..clear()
      ..addAll(list.map((e) => MemoryItem.fromJson(e as Map<String, dynamic>)));
  }

  bool _isDuplicate(String text) {
    final t = _normalize(text);
    return _items.any((m) => _normalize(m.text) == t);
  }

  String _normalize(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// 메모리 1개 추가(중복/빈값 무시). 최신순 앞에.
  Future<void> add(String text, {String persona = ''}) async {
    final t = text.trim();
    if (t.isEmpty || _isDuplicate(t)) return;
    _items.insert(0, MemoryItem(text: t, createdAt: _today(), persona: persona));
    notifyListeners();
    await _persist();
  }

  /// 여러 개 한꺼번에(자동 추출 결과).
  Future<void> addAll(Iterable<String> texts, {String persona = ''}) async {
    var changed = false;
    for (final raw in texts) {
      final t = raw.trim();
      if (t.isEmpty || _isDuplicate(t)) continue;
      _items.insert(0, MemoryItem(text: t, createdAt: _today(), persona: persona));
      changed = true;
    }
    if (changed) {
      notifyListeners();
      await _persist();
    }
  }

  Future<void> removeAt(int index) async {
    if (index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    notifyListeners();
    await _persist();
  }

  String _today() {
    final n = DateTime.now();
    String two(int x) => x.toString().padLeft(2, '0');
    return '${n.year}.${two(n.month)}.${two(n.day)}';
  }

  Future<void> _persist() async {
    if (_prefs == null) return;
    final list = _items.map((e) => e.toJson()).toList();
    await _prefs!.setString(_kMemories, jsonEncode(list));
    unawaited(CloudKV.set(_kMemories, list));
  }

  Future<void> reloadForCurrentUser() async {
    if (!SupabaseService.instance.enabled) return;
    _items.clear();
    final remote = await CloudKV.get(_kMemories);
    if (remote is List) _decode(remote);
    await _persist();
    notifyListeners();
  }

  Future<void> clearForLogout() async {
    if (!SupabaseService.instance.enabled) return;
    _items.clear();
    await _prefs?.remove(_kMemories);
    notifyListeners();
  }
}
