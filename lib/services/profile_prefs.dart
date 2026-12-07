import 'package:shared_preferences/shared_preferences.dart';

/// 로그인과 무관하게 유지되는 "표시 이름(호칭)".
///
/// 마이페이지에서 설정하고, AI 대화에서 사용자를 부를 때 사용한다.
/// (로그인 프로필 이름이 있으면 그걸 우선 쓰고, 없을 때 이 값을 쓴다)
class ProfilePrefs {
  ProfilePrefs._();
  static final ProfilePrefs instance = ProfilePrefs._();

  static const _kName = 'v2_display_name';
  String _name = '';

  /// 설정한 표시 이름(없으면 빈 문자열).
  String get name => _name;

  /// main() 에서 1회 호출.
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _name = p.getString(_kName) ?? '';
  }

  Future<void> setName(String name) async {
    _name = name.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kName, _name);
  }
}
