import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../routes/app_routes.dart';
import '../../services/lock_service.dart';
import '../../widgets/lock_dialogs.dart';
import '../../widgets/v2_bottom_nav.dart';

/// 채팅(대화) 목록 화면 (Figma: iPhone 14 & 15 Pro - 89 / 817:1638).
///
/// 제목 "채팅" + 필터(전체/구나/고미/리미) + 대화 카드 목록 + 하단 탭(채팅).
/// 카드색은 design_context 미확보로 홈 토큰(#ffebeb) 추정 적용.
class ChatListV2Screen extends StatefulWidget {
  const ChatListV2Screen({super.key});

  @override
  State<ChatListV2Screen> createState() => _ChatListV2ScreenState();
}

class _ChatListV2ScreenState extends State<ChatListV2Screen> {
  static const _brown = Color(0xFF90796A);
  static const _main = Color(0xFFFF8E88);
  static const _cardBg = Color(0xFFFFEBEB);
  static const _msgGray = Color(0xFFC4A4A4);

  static const _filters = ['전체', '즐겨찾기', '구나', '고미', '리미'];
  int _filter = 0;

  // 현재 필터에 보이는 대화의 "원본 인덱스" 목록. (즐겨찾기 토글은 원본 인덱스 기준)
  List<int> get _visibleIndices {
    final sel = _filters[_filter];
    final all = [
      for (var i = 0; i < _items.length; i++)
        if (!_deleted.contains(i)) i
    ];
    switch (sel) {
      case '전체':
        return all;
      case '즐겨찾기':
        return all.where(_favorites.contains).toList();
      default: // 페르소나 이름
        return all.where((i) => _items[i].$1 == sel).toList();
    }
  }

  // 즐겨찾기(별) 상태 — 대화 인덱스 기준. 별 탭으로 추가/해제, 로컬에 영구 저장.
  static const _favKey = 'v2_chat_favorites';
  static const _lockedKey = 'v2_chat_locked';
  static const _deletedKey = 'v2_chat_deleted';
  final Set<int> _favorites = {};
  final Set<int> _locked = {};
  final Set<int> _deleted = {};
  bool _lockEnabled = false; // 잠금 비밀번호가 설정돼 있는지

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final fav = prefs.getStringList(_favKey);
    final locked = prefs.getStringList(_lockedKey) ?? const [];
    final deleted = prefs.getStringList(_deletedKey) ?? const [];
    final hasPw = await LockService.instance.hasPassword();
    if (!mounted) return;
    setState(() {
      _favorites
        ..clear()
        ..addAll(fav == null
            ? const {0, 3} // 최초 기본값
            : fav.map(int.tryParse).whereType<int>());
      _locked
        ..clear()
        ..addAll(locked.map(int.tryParse).whereType<int>());
      _deleted
        ..clear()
        ..addAll(deleted.map(int.tryParse).whereType<int>());
      _lockEnabled = hasPw;
    });
  }

  Future<void> _saveSet(String key, Set<int> s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, s.map((e) => '$e').toList());
  }

  void _toggleFavorite(int i) {
    setState(() {
      if (!_favorites.remove(i)) _favorites.add(i);
    });
    _saveSet(_favKey, _favorites);
  }

  // 잠금이 '실제로 걸린' 상태: 인덱스가 잠김 목록에 있고 비밀번호도 설정돼 있을 때.
  bool _isLocked(int i) => _lockEnabled && _locked.contains(i);

  /// 대화 열기 — 잠겨 있으면 비밀번호 확인 후 입장.
  Future<void> _openConversation(int i) async {
    if (_isLocked(i)) {
      final ok = await promptLockPassword(context);
      if (!ok || !mounted) return;
    }
    if (!mounted) return;
    Navigator.of(context).pushNamed(AppRoutes.chatV2, arguments: _items[i].$1);
  }

  /// 길게 눌러: 잠금/해제 · 삭제.
  Future<void> _showActions(int i) async {
    final locked = _locked.contains(i);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(
                  locked ? Icons.lock_open_rounded : Icons.lock_rounded,
                  color: _main),
              title: Text(locked ? '잠금 해제' : '잠금', style: _sheetStyle()),
              onTap: () => Navigator.pop(ctx, 'lock'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded,
                  color: Color(0xFFE2756F)),
              title: Text('삭제',
                  style: _sheetStyle(color: const Color(0xFFE2756F))),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'lock') await _toggleLock(i);
    if (action == 'delete') await _deleteConversation(i);
  }

  Future<void> _toggleLock(int i) async {
    final locked = _locked.contains(i);
    if (locked) {
      if (_lockEnabled) {
        final ok = await promptLockPassword(context, title: '잠금을 해제할게요');
        if (!ok) return;
      }
      setState(() => _locked.remove(i));
    } else {
      final hasPw = await LockService.instance.hasPassword();
      if (!mounted) return;
      if (!hasPw) {
        setState(() => _lockEnabled = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('먼저 마이페이지에서 잠금 비밀번호를 설정해주세요'),
        ));
        return;
      }
      setState(() {
        _lockEnabled = true;
        _locked.add(i);
      });
    }
    await _saveSet(_lockedKey, _locked);
  }

  Future<void> _deleteConversation(int i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFCF9),
        title: Text('대화를 삭제할까요?', style: _sheetStyle()),
        content: Text('삭제한 대화는 목록에서 사라져요.',
            style: _sheetStyle(color: _msgGray, size: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('취소', style: _sheetStyle(color: _msgGray, size: 14)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('삭제',
                style: _sheetStyle(color: const Color(0xFFE2756F), size: 14)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleted.add(i));
    await _saveSet(_deletedKey, _deleted);
  }

  TextStyle _sheetStyle({Color color = _brown, double size = 16}) => TextStyle(
        fontFamily: 'HumanBeomseokNeo',
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
      );

  // 임시 목록 데이터. (아바타 에셋은 char_*.png 재사용)
  static const _items = [
    ('리미', 'assets/brand/char_rimi.png', '대화 요약 대화 요약'),
    ('고미', 'assets/brand/char_gomi.png', '대화 요약 대화 요약'),
    ('구나', 'assets/brand/char_guna.png', '대화 요약 대화 요약'),
    ('리미', 'assets/brand/char_rimi.png',
        '걍 얼른 크리스마스가 도ㅇㅣ엇으면 좋겟습니다!! 곧 배구를 할 생각에 신이 나지만 이제 ㅇ호연쌤 수업이라 조금 별로.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F2),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 제목
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                '채팅',
                style: TextStyle(
                  fontFamily: 'HumanBeomseokNeo',
                  fontSize: 28,
                  color: _brown,
                  fontWeight: FontWeight.w700,
                  fontVariations: [FontVariation('wght', 700)],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 필터 칩
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final on = i == _filter;
                  return GestureDetector(
                    onTap: () => setState(() => _filter = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? _main : Colors.white,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                            color: on ? _main : const Color(0xFFEADFD3)),
                      ),
                      child: Text(
                        _filters[i],
                        style: TextStyle(
                          fontFamily: 'HumanBeomseokNeo',
                          fontSize: 14,
                          color: on ? Colors.white : _brown,
                          fontWeight: FontWeight.w700,
                          fontVariations: const [FontVariation('wght', 700)],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // 대화 카드 목록 (필터 적용)
            Expanded(
              child: Builder(
                builder: (_) {
                  final visible = _visibleIndices;
                  if (visible.isEmpty) {
                    return Center(
                      child: Text(
                        _filters[_filter] == '즐겨찾기'
                            ? '즐겨찾기한 대화가 없어요'
                            : '대화가 없어요',
                        style: const TextStyle(
                          fontFamily: 'HumanBeomseokNeo',
                          fontSize: 14,
                          color: _msgGray,
                          fontWeight: FontWeight.w600,
                          fontVariations: [FontVariation('wght', 600)],
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, j) {
                      final i = visible[j];
                      final (name, asset, summary) = _items[i];
                      return _ConvCard(
                        name: name,
                        asset: asset,
                        summary: summary,
                        favorited: _favorites.contains(i),
                        locked: _isLocked(i),
                        onToggleFavorite: () => _toggleFavorite(i),
                        onTap: () => _openConversation(i),
                        onLongPress: () => _showActions(i),
                      );
                    },
                  );
                },
              ),
            ),
            V2BottomNav(
              current: 1,
              onTap: (i) {
                if (i == 0) {
                  Navigator.of(context)
                      .pushNamedAndRemoveUntil(AppRoutes.homeV2, (r) => false);
                } else if (i == 2) {
                  Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.reportListV2);
                } else if (i == 3) {
                  Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.giftV2);
                } else if (i == 4) {
                  Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.mypageV2);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ConvCard extends StatelessWidget {
  const _ConvCard({
    required this.name,
    required this.asset,
    required this.summary,
    required this.favorited,
    required this.locked,
    required this.onToggleFavorite,
    required this.onTap,
    required this.onLongPress,
  });
  final String name;
  final String asset;
  final String summary;
  final bool favorited;
  final bool locked;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
      height: 78,
      decoration: BoxDecoration(
        color: _ChatListV2ScreenState._cardBg,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            // 구나 원본은 세로로 꽉 찬(여백 없는) 프레임이라 cover 시 과하게 커 보이고
            // 얼굴만 크게 잘린다. → 구나는 contain 으로 전체를 보여주되, 위 더듬이가
            // 세로를 먹는 만큼 여백을 적게 줘 몸통 크기를 다른 캐릭터와 맞춘다.
            child: Padding(
              padding: EdgeInsets.all(asset.contains('char_guna') ? 3 : 0),
              child: Image.asset(
                asset,
                fit: asset.contains('char_guna')
                    ? BoxFit.contain
                    : BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: 'HumanBeomseokNeo',
                    fontSize: 16,
                    color: _ChatListV2ScreenState._brown,
                    fontWeight: FontWeight.w700,
                    fontVariations: [FontVariation('wght', 700)],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'HumanBeomseokNeo',
                    fontSize: 10,
                    height: 1.4,
                    color: _ChatListV2ScreenState._msgGray,
                    fontWeight: FontWeight.w700,
                    fontVariations: [FontVariation('wght', 700)],
                  ),
                ),
              ],
            ),
          ),
          if (locked)
            const Padding(
              padding: EdgeInsets.only(right: 2, top: 2),
              child: Icon(Icons.lock_rounded,
                  size: 16, color: Color(0xFFBBA68F)),
            ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggleFavorite,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                favorited ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 20,
                color: favorited
                    ? const Color(0xFFFFCD8C)
                    : const Color(0xFFD6C3B4),
              ),
            ),
          ),
          // "..." — 이 대화만 잠금/삭제 (원하는 몇 개만 잠글 수 있게).
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onLongPress,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child:
                  Icon(Icons.more_vert, size: 20, color: Color(0xFFC7B6A6)),
            ),
          ),
        ],
      ),
    ),
    );
  }
}
