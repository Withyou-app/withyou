import 'package:flutter/material.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/memory_store.dart';
import '../../services/profile_prefs.dart';
import '../../widgets/lock_dialogs.dart';
import '../../widgets/v2_bottom_nav.dart';

/// v2 마이페이지 화면 (Figma: iPhone 14 & 15 Pro - 91 / 817:1845).
///
/// 프로필(사진·ID·이메일·편집) / 저장 메모리(기억 개수 + 세션 목록) /
/// 동의 내역 / 로그아웃 / 하단 탭(마이).
///
/// 프로필 사진은 미제공이라 원형 placeholder 로 비워둔다. (asset 채우면 교체)
class MypageV2Screen extends StatefulWidget {
  const MypageV2Screen({super.key});

  static const _bg = Color(0xFFFFF9F2);
  static const _brown = Color(0xFF90796A);
  static const _main = Color(0xFFFF8E88);
  static const _gray = Color(0xFFC4A4A4);
  static const _hint = Color(0xFFD4BBA9);

  // 임시 표시값.
  static const _email = 'dlapdlf@gamil.com';
  static const _consents = ['개인정보 수집 이용', '뭐 또다른 어떤 내역'];

  @override
  State<MypageV2Screen> createState() => _MypageV2ScreenState();
}

class _MypageV2ScreenState extends State<MypageV2Screen> {
  static const _bg = MypageV2Screen._bg;
  static const _brown = MypageV2Screen._brown;
  static const _main = MypageV2Screen._main;
  static const _gray = MypageV2Screen._gray;
  static const _hint = MypageV2Screen._hint;
  static const _email = MypageV2Screen._email;
  static const _consents = MypageV2Screen._consents;

  // AI가 부를 이름(표시 이름). 마이페이지에서 인라인으로 바로 수정.
  String _name = '';
  bool _editing = false;
  final _nameCtl = TextEditingController();
  final _nameFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _name = ProfilePrefs.instance.name;
    // 입력창 밖을 탭(포커스 해제)하면 자동 저장.
    _nameFocus.addListener(() {
      if (!_nameFocus.hasFocus && _editing) _saveInline();
    });
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _startEdit() {
    setState(() {
      _editing = true;
      _nameCtl.text = _name;
      _nameCtl.selection =
          TextSelection.collapsed(offset: _nameCtl.text.length);
    });
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _nameFocus.requestFocus());
  }

  Future<void> _saveInline() async {
    final name = _nameCtl.text.trim();
    await ProfilePrefs.instance.setName(name);
    await AuthService.instance.setName(name); // 로그인 시 서버 프로필도 갱신(아니면 무시)
    if (!mounted) return;
    setState(() {
      _name = name;
      _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 제목
                    const Text(
                      '마이페이지',
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 28,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 프로필
                    Row(
                      children: [
                        _Avatar(),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 이름: 탭하면 그 자리에서 둥근 입력칸 + 체크로 바로 수정.
                              _editing
                                  ? Row(
                                      children: [
                                        Flexible(
                                          child: IntrinsicWidth(
                                            child: TextField(
                                              controller: _nameCtl,
                                              focusNode: _nameFocus,
                                              maxLength: 12,
                                              textInputAction:
                                                  TextInputAction.done,
                                              onSubmitted: (_) => _saveInline(),
                                              cursorColor: _main,
                                              style: const TextStyle(
                                                fontFamily: 'HumanBeomseokNeo',
                                                fontSize: 18,
                                                color: _brown,
                                                fontWeight: FontWeight.w700,
                                                fontVariations: [
                                                  FontVariation('wght', 700)
                                                ],
                                              ),
                                              decoration: const InputDecoration(
                                                isCollapsed: true,
                                                counterText: '',
                                                filled: false,
                                                contentPadding: EdgeInsets.zero,
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
                                                hintText: '이름',
                                                hintStyle: TextStyle(
                                                  color: _hint,
                                                  fontFamily: 'HumanBeomseokNeo',
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.edit,
                                            size: 15, color: _gray),
                                      ],
                                    )
                                  : GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _startEdit,
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _name.isEmpty ? '이름 설정' : _name,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'HumanBeomseokNeo',
                                                fontSize: 18,
                                                color: _name.isEmpty
                                                    ? _hint
                                                    : _brown,
                                                fontWeight: FontWeight.w700,
                                                fontVariations: const [
                                                  FontVariation('wght', 700)
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Icon(Icons.edit,
                                              size: 15, color: _gray),
                                        ],
                                      ),
                                    ),
                              const SizedBox(height: 8),
                              const Text(
                                _email,
                                style: TextStyle(
                                  fontFamily: 'HumanBeomseokNeo',
                                  fontSize: 15,
                                  color: _gray,
                                  fontWeight: FontWeight.w600,
                                  fontVariations: [FontVariation('wght', 600)],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // 저장 메모리 — AI가 기억하는 '나에 대한 메모'(탭하면 관리).
                    ListenableBuilder(
                      listenable: MemoryStore.instance,
                      builder: (context, _) {
                        final mems = MemoryStore.instance.items;
                        void openMemory() => Navigator.of(context)
                            .pushNamed(AppRoutes.memoryV2);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: openMemory,
                              child: const Row(
                                children: [
                                  Text(
                                    '저장 메모리',
                                    style: TextStyle(
                                      fontFamily: 'HumanBeomseokNeo',
                                      fontSize: 16,
                                      color: _brown,
                                      fontWeight: FontWeight.w700,
                                      fontVariations: [FontVariation('wght', 700)],
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.chevron_right,
                                      size: 20, color: _hint),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              mems.isEmpty
                                  ? '대화를 나누면 AI가 기억할 것을 모아둬요'
                                  : '${mems.length}개를 기억하고 있어요',
                              style: const TextStyle(
                                fontFamily: 'HumanBeomseokNeo',
                                fontSize: 13,
                                color: _gray,
                                fontWeight: FontWeight.w600,
                                fontVariations: [FontVariation('wght', 600)],
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (mems.isEmpty)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: openMemory,
                                child: const _SessionRow(label: '메모리 관리하기'),
                              )
                            else
                              for (final m in mems.take(3)) ...[
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: openMemory,
                                  child: _SessionRow(label: m.text),
                                ),
                                const SizedBox(height: 12),
                              ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    // 동의 내역
                    const Text(
                      '동의 내역',
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 16,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final c in _consents) ...[
                      _ConsentRow(label: c),
                      const SizedBox(height: 14),
                    ],
                    const SizedBox(height: 10),
                    // 대화 잠금(설정) — 비밀번호 설정/변경/삭제
                    const Text(
                      '대화 잠금',
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 16,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showManageLockPasswordDialog(context),
                      child: Row(
                        children: const [
                          Icon(Icons.lock_rounded, size: 18, color: _main),
                          SizedBox(width: 8),
                          Text(
                            '잠금 비밀번호 설정 / 변경',
                            style: TextStyle(
                              fontFamily: 'HumanBeomseokNeo',
                              fontSize: 15,
                              color: _brown,
                              fontWeight: FontWeight.w600,
                              fontVariations: [FontVariation('wght', 600)],
                            ),
                          ),
                          Spacer(),
                          Icon(Icons.chevron_right, size: 20, color: _hint),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 로그아웃
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                      child: const Text(
                        '로그아웃',
                        style: TextStyle(
                          fontFamily: 'HumanBeomseokNeo',
                          fontSize: 15,
                          color: _hint,
                          fontWeight: FontWeight.w700,
                          fontVariations: [FontVariation('wght', 700)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            V2BottomNav(
              current: 4,
              onTap: (i) {
                switch (i) {
                  case 0:
                    Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRoutes.homeV2, (r) => false);
                    break;
                  case 1:
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.chatListV2);
                    break;
                  case 2:
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.reportListV2);
                    break;
                  case 3:
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.giftV2);
                    break;
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// 프로필 사진 placeholder (98×98 원형). asset 채우면 교체.
class _Avatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 98,
      height: 98,
      decoration: const BoxDecoration(
        color: Color(0xFFF7EFE7),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: Image.asset(
        'assets/brand/mypage_profile.png',
        width: 98,
        height: 98,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.person, size: 46, color: Color(0xFFD4BBA9)),
      ),
    );
  }
}

/// 저장 메모리 세션 행.
class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'HumanBeomseokNeo',
                fontSize: 15,
                color: MypageV2Screen._brown,
                fontWeight: FontWeight.w600,
                fontVariations: [FontVariation('wght', 600)],
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right,
              size: 20, color: MypageV2Screen._hint),
        ],
      ),
    );
  }
}

/// 동의 내역 행: 항목명 + 동의함.
class _ConsentRow extends StatelessWidget {
  const _ConsentRow({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'HumanBeomseokNeo',
            fontSize: 14,
            color: MypageV2Screen._brown,
            fontWeight: FontWeight.w600,
            fontVariations: [FontVariation('wght', 600)],
          ),
        ),
        const Text(
          '동의함',
          style: TextStyle(
            fontFamily: 'HumanBeomseokNeo',
            fontSize: 14,
            color: MypageV2Screen._main,
            fontWeight: FontWeight.w700,
            fontVariations: [FontVariation('wght', 700)],
          ),
        ),
      ],
    );
  }
}
