import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 대화 잠금용 앱 비밀번호(설정에서 1개 지정).
///
/// 보안: 평문을 저장하지 않는다. 임의 솔트 + SHA-256 해시만 로컬에 보관하고,
/// 검증 시 같은 솔트로 해시해 비교한다. (로컬 기기 보호용 — 서버 인증과는 별개)
class LockService {
  LockService._();
  static final LockService instance = LockService._();

  static const _kHash = 'v2_lock_pw_hash';
  static const _kSalt = 'v2_lock_pw_salt';

  SharedPreferences? _p;
  Future<SharedPreferences> get _prefs async =>
      _p ??= await SharedPreferences.getInstance();

  /// 잠금 비밀번호가 설정돼 있는지.
  Future<bool> hasPassword() async {
    final p = await _prefs;
    return (p.getString(_kHash) ?? '').isNotEmpty;
  }

  /// 새 비밀번호 저장(솔트 재생성 + 해시).
  Future<void> setPassword(String pw) async {
    final p = await _prefs;
    final salt = _randomSalt();
    await p.setString(_kSalt, salt);
    await p.setString(_kHash, _hash(pw, salt));
  }

  /// 입력 비밀번호가 맞는지. (미설정이면 false)
  Future<bool> verify(String pw) async {
    final p = await _prefs;
    final salt = p.getString(_kSalt);
    final hash = p.getString(_kHash);
    if (salt == null || hash == null) return false;
    return _hash(pw, salt) == hash;
  }

  /// 비밀번호 삭제(잠금 기능 끄기).
  Future<void> clearPassword() async {
    final p = await _prefs;
    await p.remove(_kHash);
    await p.remove(_kSalt);
  }

  String _hash(String pw, String salt) =>
      sha256.convert(utf8.encode('$salt::$pw')).toString();

  String _randomSalt() {
    final r = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }
}
