import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/crisis_resources.dart';
import '../../models/gift_v2.dart';
import '../../routes/app_routes.dart';
import '../../services/ai/ai_service.dart';
import '../../services/ai/ai_types.dart';
import '../../services/memory_store.dart';
import '../../services/report_store.dart';
import '../../services/safety_log_store.dart';
import '../../services/safety_service.dart';

/// v2 채팅 화면 (Figma: iPhone 14 & 15 Pro - 86 / 767:691).
///
/// 상단 헤더(뒤로 + 페르소나명 + 크레딧) / 말풍선 목록 / 하단 입력바.
/// 선택한 페르소나로 [AiService] 와 실제 대화한다(키 없으면 데모 응답).
/// AI가 선물을 추천하면 말풍선 아래에 "🎁 선물하기" 칩이 떠 구매 화면으로 연결된다.
class ChatV2Screen extends StatefulWidget {
  const ChatV2Screen({super.key, this.persona = '고미'});

  /// 진입 시 페르소나. persona_select 에서 라우트 arguments(String) 로도 전달 가능.
  final String persona;

  @override
  State<ChatV2Screen> createState() => _ChatV2ScreenState();
}

class _ChatV2ScreenState extends State<ChatV2Screen> {
  static const _bg = Color(0xFFFFF9F2);
  static const _brown = Color(0xFF90796A);
  static const _aiBubble = Color(0xFFF4E9DC);
  static const _aiText = Color(0xFFCCB3A3); // 힌트/아이콘용(연한색)
  static const _aiBubbleText = Color(0xFF6E5A4A); // 말풍선 글자(가독성용 진한 갈색)
  static const _userBubble = Color(0xFFFFC8C5);
  static const _userText = Color(0xFFF47C76); // 전송 아이콘용(코랄)
  static const _userBubbleText = Color(0xFF9E3B38); // 말풍선 글자(가독성용 진한 로즈)
  static const _inputBorder = Color(0xFFE8D3B8);
  static const _creditBg = Color(0xFFFCD7D7);

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<AiMessage> _history = []; // AI 전달용
  final List<_Msg> _msgs = []; // 화면 표시용
  bool _sending = false;
  bool _ending = false;
  bool _seeded = false;
  String _persona = '고미';
  final int _credit = 16; // 표시용(실제 차감은 백엔드)

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    final arg = ModalRoute.of(context)?.settings.arguments;
    _persona = (arg is String && arg.isNotEmpty) ? arg : widget.persona;
    // 첫 인사(페르소나별).
    _msgs.add(_Msg(fromUser: false, text: _greeting(_persona)));
    _seeded = true;
  }

  String _greeting(String p) {
    switch (p) {
      case '구나':
        return '안녕, 나는 구나야. 오늘 하루 마음은 어땠어? 편하게 들려줘.';
      case '리미':
        return '안녕, 나는 리미야. 무슨 일이든 같이 들여다보자. 오늘 어땠어?';
      case '고미':
      default:
        return '안녕, 나는 고미야. 오늘 어떤 고민이 있어? 차분히 들어볼게.';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    final risk = SafetyService.classify(text);
    setState(() {
      _msgs.add(_Msg(fromUser: true, text: text));
      // 고위험 발화: 검증된 긴급 자원 카드를 즉시 띄운다(안전 우선).
      if (risk == SafetyLevel.high) {
        _msgs.add(_Msg(fromUser: false, text: '', crisis: true));
      }
      _history.add(AiMessage(role: AiRole.user, text: text));
      _sending = true;
    });
    // 위험 로그 기록(medium/high). 원문은 관리자 모니터링용.
    if (risk != SafetyLevel.low) {
      SafetyLogStore.instance.log(
        risk,
        risk == SafetyLevel.high ? '위기 자원 카드 표시' : '안전 안내 문구 추가',
        text: text,
      );
    }
    _scrollToBottom();
    try {
      final reply =
          await AiService.instance.reply(persona: _persona, history: _history);
      // medium: 답변 끝에 안전 안내 1문장. 위기(선물 차단): low 일 때만 선물.
      final replyText = risk == SafetyLevel.medium
          ? reply.text + SafetyService.mediumNotice
          : reply.text;
      final gift = (reply.recommendGift && risk == SafetyLevel.low)
          ? giftV2ByName(reply.giftName)
          : null;
      if (!mounted) return;
      setState(() {
        _msgs.add(_Msg(fromUser: false, text: replyText, gift: gift));
        _history.add(AiMessage(role: AiRole.model, text: reply.text));
        _sending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _msgs.add(_Msg(
            fromUser: false, text: '지금은 답하기가 조금 어려워. 잠시 뒤 다시 말 걸어줄래?'));
        _sending = false;
      });
    }
    _scrollToBottom();
  }

  /// 뒤로가기: 사용자가 대화한 적 있으면 마음 리포트를 생성·저장하고 상세로 이동,
  /// 아니면 그냥 닫는다. (세션 완료 시 리포트 — 스펙 §4)
  Future<void> _onBack() async {
    if (_ending) return;
    final hasUserMsg = _history.any((m) => m.role == AiRole.user);
    if (!hasUserMsg) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _ending = true);
    try {
      final now = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      final createdAt = '${now.year}.${two(now.month)}.${two(now.day)}';
      final report = await AiService.instance.generateReport(
        persona: _persona,
        history: _history,
        createdAt: createdAt,
      );
      await ReportStore.instance.add(report);
      // 사용자에 대해 기억할 사실 추출·저장(다음 대화에 반영). 실 제공자만 동작.
      final memories = await AiService.instance
          .extractMemories(persona: _persona, history: _history);
      if (memories.isNotEmpty) {
        await MemoryStore.instance.addAll(memories, persona: _persona);
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.reportDetailV2,
        arguments: report,
      );
    } catch (_) {
      if (mounted) Navigator.of(context).maybePop();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            // 헤더
            SizedBox(
              height: 60,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _onBack,
                          child: Image.asset('assets/brand/back_icon.png',
                              width: 32, height: 32),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _persona,
                              style: const TextStyle(
                                fontFamily: 'HumanBeomseokNeo',
                                fontSize: 26,
                                height: 1.0,
                                color: _brown,
                                fontWeight: FontWeight.w700,
                                fontVariations: [FontVariation('wght', 700)],
                              ),
                            ),
                            // AI 고지(AI기본법): 대화 상대가 AI임을 표시.
                            const Text(
                              'AI 친구',
                              style: TextStyle(
                                fontFamily: 'HumanBeomseokNeo',
                                fontSize: 11,
                                height: 1.0,
                                color: Color(0xFFC4A4A4),
                                fontWeight: FontWeight.w600,
                                fontVariations: [FontVariation('wght', 600)],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _creditBg,
                        borderRadius: BorderRadius.circular(200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.monetization_on,
                              size: 26, color: Color(0xFFFFCD8C)),
                          const SizedBox(width: 4),
                          Text(
                            '$_credit',
                            style: const TextStyle(
                              fontFamily: 'HumanBeomseokNeo',
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontVariations: [FontVariation('wght', 700)],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 대화 영역
            Expanded(
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                        itemCount: _msgs.length + (_sending ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (_sending && i == _msgs.length) {
                            return const _TypingBubble();
                          }
                          final m = _msgs[i];
                          if (m.crisis) return const _CrisisCard();
                          if (m.fromUser) return _UserBubble(m.text);
                          return _AiBubble(
                            text: m.text,
                            gift: m.gift,
                            onGiftTap: m.gift == null
                                ? null
                                : () => Navigator.of(context).pushNamed(
                                    AppRoutes.giftPurchaseV2,
                                    arguments: m.gift),
                          );
                        },
                      ),
                    ),
                    // 입력바 — 길어지면 여러 줄로 늘어나고(최대 5줄), 그 뒤엔 내부 스크롤.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.fromLTRB(20, 4, 6, 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _inputBorder, width: 1.4),
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: Row(
                          // 줄이 늘어나도 전송 버튼은 아래쪽에 고정.
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                child: TextField(
                                  controller: _controller,
                                  minLines: 1,
                                  maxLines: 5,
                                  // 긴 글은 자동 줄바꿈(최대 5줄)하되, 엔터는 전송.
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _send(),
                                  style: const TextStyle(
                                    fontFamily: 'HumanBeomseokNeo',
                                    fontSize: 14,
                                    height: 1.3,
                                    color: _brown,
                                    fontWeight: FontWeight.w600,
                                    fontVariations: [FontVariation('wght', 600)],
                                  ),
                                  decoration: const InputDecoration(
                                    isCollapsed: true,
                                    // 전역 inputDecorationTheme(채움 박스+포커스 테두리)가
                                    // 알약 안에 겹쳐 보이지 않도록 모두 해제.
                                    filled: false,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    hintText: '자유롭게 입력하세요',
                                    hintStyle: TextStyle(
                                      fontFamily: 'HumanBeomseokNeo',
                                      fontSize: 14,
                                      color: _aiText,
                                      fontWeight: FontWeight.w700,
                                      fontVariations: [FontVariation('wght', 700)],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _sending ? null : _send,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 40, minHeight: 40),
                              icon: Icon(Icons.send_rounded,
                                  size: 24,
                                  color: _sending ? _aiText : _userText),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 화면 표시용 메시지(+ AI가 추천한 선물).
class _Msg {
  _Msg({
    required this.fromUser,
    required this.text,
    this.gift,
    this.crisis = false,
  });
  final bool fromUser;
  final String text;
  final GiftV2? gift;
  final bool crisis; // 위기 자원 카드 메시지
}

class _AiBubble extends StatelessWidget {
  const _AiBubble({required this.text, this.gift, this.onGiftTap});
  final String text;
  final GiftV2? gift;
  final VoidCallback? onGiftTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: _ChatV2ScreenState._aiBubble,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontFamily: 'HumanBeomseokNeo',
                  fontSize: 14,
                  height: 1.3,
                  color: _ChatV2ScreenState._aiBubbleText,
                  fontWeight: FontWeight.w600,
                  fontVariations: [FontVariation('wght', 600)],
                ),
              ),
            ),
          ),
          ),
          if (gift != null) ...[
            const SizedBox(height: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onGiftTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFC8C5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.card_giftcard,
                        size: 18, color: Color(0xFFFF8E88)),
                    const SizedBox(width: 8),
                    Text(
                      '${gift!.name} 선물하기',
                      style: const TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 13,
                        color: Color(0xFFF47C76),
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right,
                        size: 18, color: Color(0xFFF47C76)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72,
          ),
          child: Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: _ChatV2ScreenState._userBubble,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'HumanBeomseokNeo',
              fontSize: 14,
              height: 1.3,
              color: _ChatV2ScreenState._userBubbleText,
              fontVariations: [FontVariation('wght', 500)],
            ),
          ),
          ),
        ),
      ),
    );
  }
}

/// AI가 응답을 만드는 동안 보여주는 "…" 말풍선.
class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            '…',
            style: TextStyle(
              fontFamily: 'HumanBeomseokNeo',
              fontSize: 20,
              color: _ChatV2ScreenState._aiText,
              fontWeight: FontWeight.w700,
              fontVariations: [FontVariation('wght', 700)],
            ),
          ),
        ),
      ),
    );
  }
}

/// 위기(고위험) 발화 감지 시 띄우는 긴급 도움 카드.
/// 번호는 AI가 아니라 '앱'이 제공하는 검증된 자원(crisis_resources.dart).
/// 탭하면 전화 다이얼에 번호가 입력된 채 '열리기만' 한다 — 자동 통화는 하지 않는다.
/// (tel: 스킴은 전화앱을 열 뿐 통화 버튼은 사용자가 직접 누른다. 앱이 임의로 걸지 않음.)
/// EAP 번호 미설정 시 안내만 표시.
class _CrisisCard extends StatelessWidget {
  const _CrisisCard();

  static const _brown = Color(0xFF90796A);
  static const _main = Color(0xFFFF8E88);
  static const _gray = Color(0xFFB79E8E);

  // tel: 스킴 — 전화 다이얼만 연다(ACTION_DIAL). 자동 통화(ACTION_CALL) 아님.
  Future<void> _call(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  TextStyle _t(double size, Color c, {int w = 700}) => TextStyle(
        fontFamily: 'HumanBeomseokNeo',
        fontSize: size,
        color: c,
        fontWeight: FontWeight.w700,
        fontVariations: [FontVariation('wght', w.toDouble())],
      );

  @override
  Widget build(BuildContext context) {
    final resources = [...kNationalCrisisResources, kEapCrisisResource];
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1EF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFFC8C5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.favorite_rounded, size: 18, color: _main),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('혼자 견디지 않아도 괜찮아요', style: _t(15, _brown)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '지금 많이 힘들다면, 아래 번호로 전문가와 이야기할 수 있어요. (탭하면 전화 다이얼이 열려요)',
              style: _t(12, _gray, w: 600),
            ),
            const SizedBox(height: 12),
            for (final r in resources) ...[
              _ResourceRow(resource: r, onCall: _call),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResourceRow extends StatelessWidget {
  const _ResourceRow({required this.resource, required this.onCall});
  final CrisisResource resource;
  final Future<void> Function(String) onCall;

  @override
  Widget build(BuildContext context) {
    final callable = resource.phone.isNotEmpty;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: callable ? () => onCall(resource.phone) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFAD6D3)),
        ),
        child: Row(
          children: [
            Icon(callable ? Icons.call_rounded : Icons.info_outline_rounded,
                size: 18, color: _CrisisCard._main),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(resource.name,
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 13,
                        color: _CrisisCard._brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: const [FontVariation('wght', 700)],
                      )),
                  if (resource.note.isNotEmpty)
                    Text(resource.note,
                        style: const TextStyle(
                          fontFamily: 'HumanBeomseokNeo',
                          fontSize: 11,
                          color: _CrisisCard._gray,
                          fontWeight: FontWeight.w600,
                          fontVariations: [FontVariation('wght', 600)],
                        )),
                ],
              ),
            ),
            Text(
              callable ? resource.phone : '설정 필요',
              style: TextStyle(
                fontFamily: 'HumanBeomseokNeo',
                fontSize: callable ? 15 : 12,
                color: callable ? const Color(0xFFF47C76) : _CrisisCard._gray,
                fontWeight: FontWeight.w700,
                fontVariations: const [FontVariation('wght', 700)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
