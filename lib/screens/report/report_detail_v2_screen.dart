import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/mind_report.dart';
import '../../routes/app_routes.dart';
import '../../services/emotion_valence.dart';
import '../../services/report_store.dart';
import '../../widgets/v2_bottom_nav.dart';

/// v2 리포트 상세 / 마음기록 화면 (Figma: iPhone 14 & 15 Pro - 95 / 876:887).
///
/// 뒤로 + 대화 제목 / 감정 도넛(행복 36%) + 요약 / 주요 감정 변화(감정 라인차트)
/// / 오늘 내 마음 기록(입력) / 저장 버튼 / 하단 탭.
///
/// 색은 figma 변수(primary read/main, Gray/100, primary noread) 기준.
class ReportDetailV2Screen extends StatefulWidget {
  const ReportDetailV2Screen({super.key});

  static const _bg = Color(0xFFFFF9F2); // primary/10
  static const _brown = Color(0xFF90796A); // primary/read
  static const _main = Color(0xFFFF8E88); // primary/main
  static const _track = Color(0xFFEDEBEB); // Gray/100
  static const _noread = Color(0xFFCBC0B4); // primary/noread

  // 감정 도넛: 대표 감정/비율.
  static const _topEmotion = '행복';
  static const _topPercent = 36;

  @override
  State<ReportDetailV2Screen> createState() => _ReportDetailV2ScreenState();
}

class _ReportDetailV2ScreenState extends State<ReportDetailV2Screen> {
  static const _bg = ReportDetailV2Screen._bg;
  static const _brown = ReportDetailV2Screen._brown;
  static const _main = ReportDetailV2Screen._main;
  static const _track = ReportDetailV2Screen._track;
  static const _noread = ReportDetailV2Screen._noread;
  static const _topEmotion = ReportDetailV2Screen._topEmotion;
  static const _topPercent = ReportDetailV2Screen._topPercent;
  // 요약 본문: 기존 _noread(#CBC0B4)는 너무 연해 안 보여서 진한 톤으로.
  static const _summaryText = Color(0xFF6E5A4A);

  final _noteCtl = TextEditingController();
  bool _noteLoaded = false;

  @override
  void dispose() {
    _noteCtl.dispose();
    super.dispose();
  }

  Future<void> _loadNote(String key) async {
    if (_noteLoaded) return;
    _noteLoaded = true;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key);
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() => _noteCtl.text = saved);
    }
  }

  Future<void> _save(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, _noteCtl.text.trim());
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('마음 기록을 저장했어요')),
    );
    Navigator.of(context).pushReplacementNamed(AppRoutes.reportListV2);
  }

  /// 나가기 — 스택에 되돌아갈 화면이 있으면 pop, 없으면(채팅 종료 등으로
  /// 교체 진입한 경우) 리포트 목록으로 이동. 항상 리포트 영역으로 빠져나온다.
  void _exit() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacementNamed(AppRoutes.reportListV2);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 리포트 목록/대화 종료에서 넘어온 실제 리포트(없으면 샘플 표시).
    final report = ModalRoute.of(context)?.settings.arguments as MindReport?;
    final title = report?.title ?? '대화 제목';
    final emotion = (report != null && report.emotions.isNotEmpty)
        ? report.emotions.first
        : _topEmotion;
    final summary = (report != null && report.summary.isNotEmpty)
        ? report.summary
        : '오늘은 일상 속 소소한 즐거움과 만족감을 통해 행복을 느꼈으며, 긍정적이고 활기찬 하루를 보냈다.';
    final noteKey = 'v2_mood_note_${title}_${report?.createdAt ?? ''}';
    _loadNote(noteKey);
    // 도넛 %: 현재 리포트 감정의 긍정도(valence)로 산출.
    final percent = report != null
        ? (reportValence(report.emotions) * 100).round()
        : _topPercent;
    // 감정 변화: 최근 리포트(최신순)를 오래된→최신으로, 각 리포트의 '부정도
    // (1-valence)'를 y로(위=긍정, 아래=부정). 2개 미만이면 빈 상태 표시.
    final recent =
        ReportStore.instance.reports.take(7).toList().reversed.toList();
    final List<double>? moodPoints = recent.length >= 2
        ? [for (final r in recent) 1 - reportValence(r.emotions)]
        : null;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 나가기(좌상단) — 둥근 버튼으로 또렷하게.
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _exit,
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.arrow_back_rounded,
                            size: 22, color: _brown),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 대화 제목
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 24,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 28),
                    // 감정 도넛(가운데) + 요약(아래 전체폭 — 가독성·자연스러운 흐름)
                    Center(
                      child: SizedBox(
                        width: 156,
                        height: 156,
                        child: _EmotionDonut(
                          percent: percent,
                          label: emotion,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      '요약',
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 16,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      summary,
                      style: const TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 14,
                        height: 1.55,
                        color: _summaryText,
                        fontWeight: FontWeight.w600,
                        fontVariations: [FontVariation('wght', 600)],
                      ),
                    ),
                    const SizedBox(height: 28),
                    // 주요 감정 변화
                    const Text(
                      '주요 감정 변화',
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 18,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (moodPoints == null)
                      Container(
                        height: 88,
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          '감정 변화 그래프는 대화를 2번 이상 나누면 보여드려요.',
                          style: TextStyle(
                            fontFamily: 'HumanBeomseokNeo',
                            fontSize: 13,
                            height: 1.4,
                            color: _noread,
                            fontWeight: FontWeight.w600,
                            fontVariations: [FontVariation('wght', 600)],
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 120,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // y축 감정 얼굴
                            const SizedBox(
                              width: 24,
                              height: 112,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Icon(Icons.sentiment_satisfied_alt,
                                      size: 24, color: _noread),
                                  Icon(Icons.sentiment_neutral,
                                      size: 24, color: _noread),
                                  Icon(Icons.sentiment_dissatisfied,
                                      size: 24, color: _noread),
                                ],
                              ),
                            ),
                            const SizedBox(width: 25),
                            // 라인차트(실데이터)
                            Expanded(
                              child: CustomPaint(
                                painter: _MoodLinePainter(moodPoints),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 28),
                    // 오늘 내 마음 기록
                    const Text(
                      '오늘 내 마음을 기록해보세요',
                      style: TextStyle(
                        fontFamily: 'HumanBeomseokNeo',
                        fontSize: 18,
                        color: _brown,
                        fontWeight: FontWeight.w700,
                        fontVariations: [FontVariation('wght', 700)],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 195,
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _track),
                      ),
                      child: TextField(
                        controller: _noteCtl,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        cursorColor: _main,
                        style: const TextStyle(
                          fontFamily: 'HumanBeomseokNeo',
                          fontSize: 13,
                          height: 1.5,
                          color: _summaryText,
                          fontWeight: FontWeight.w600,
                          fontVariations: [FontVariation('wght', 600)],
                        ),
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: '간단하게 작성해보세요 (선택)',
                          hintStyle: TextStyle(
                            fontFamily: 'HumanBeomseokNeo',
                            fontSize: 13,
                            color: _noread,
                            fontWeight: FontWeight.w600,
                            fontVariations: [FontVariation('wght', 600)],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 저장 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: Material(
                        color: _main,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _save(noteKey),
                          child: const Center(
                            child: Text(
                              '저장',
                              style: TextStyle(
                                fontFamily: 'HumanBeomseokNeo',
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontVariations: [FontVariation('wght', 700)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            V2BottomNav(
              current: 2,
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
                  case 4:
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.mypageV2);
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

/// 감정 도넛 차트: 대표 감정 비율을 main 색 호(arc)로, 나머지는 track.
class _EmotionDonut extends StatelessWidget {
  const _EmotionDonut({required this.percent, required this.label});
  final int percent;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size(156, 156),
          painter: _DonutPainter(percent / 100),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'HumanBeomseokNeo',
                fontSize: 20,
                color: ReportDetailV2Screen._brown,
                fontWeight: FontWeight.w700,
                fontVariations: [FontVariation('wght', 700)],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '긍정 $percent%',
              style: const TextStyle(
                fontFamily: 'HumanBeomseokNeo',
                fontSize: 15,
                color: ReportDetailV2Screen._main,
                fontWeight: FontWeight.w700,
                fontVariations: [FontVariation('wght', 700)],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.ratio);
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.width - stroke) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = ReportDetailV2Screen._track;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = ReportDetailV2Screen._main;
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * ratio,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.ratio != ratio;
}

/// 감정 변화 라인차트: 0(위=행복) ~ 1(아래=슬픔) 정규화 포인트를 부드러운 곡선으로.
class _MoodLinePainter extends CustomPainter {
  _MoodLinePainter(this.points);
  final List<double> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final dx = size.width / (points.length - 1);
    final pts = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(i * dx, points[i] * size.height),
    ];

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ReportDetailV2Screen._main;

    // 부드러운 곡선 — Catmull-Rom 스플라인을 cubic bezier 로 변환해
    // "모든 점을 정확히 통과"시킨다(점과 선이 어긋나지 않도록).
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = (i + 2 < pts.length) ? pts[i + 2] : pts[i + 1];
      final c1 = Offset(p1.dx + (p2.dx - p0.dx) / 6, p1.dy + (p2.dy - p0.dy) / 6);
      final c2 = Offset(p2.dx - (p3.dx - p1.dx) / 6, p2.dy - (p3.dy - p1.dy) / 6);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    canvas.drawPath(path, line);

    // 점.
    final dotFill = Paint()..color = ReportDetailV2Screen._main;
    final dotRing = Paint()..color = Colors.white;
    for (final p in pts) {
      canvas.drawCircle(p, 6, dotFill);
      canvas.drawCircle(p, 2.5, dotRing);
    }
  }

  @override
  bool shouldRepaint(_MoodLinePainter old) => old.points != points;
}
