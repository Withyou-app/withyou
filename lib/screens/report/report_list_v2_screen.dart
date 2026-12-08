import 'package:flutter/material.dart';
import '../../routes/app_routes.dart';
import '../../services/emotion_valence.dart';
import '../../services/report_store.dart';
import '../../widgets/v2_bottom_nav.dart';

/// 리포트 목록 화면 (Figma: iPhone 14 & 15 Pro - 94 / 873:1581).
///
/// 제목 "리포트" + 리포트 카드(대화 제목·요약·날짜) + 하단 탭(리포트).
/// 카드색은 design_context 미확보로 토큰 추정 적용.
class ReportListV2Screen extends StatelessWidget {
  const ReportListV2Screen({super.key});

  static const _brown = Color(0xFF90796A);
  static const _gray = Color(0xFFC4A4A4);

  /// createdAt('2026-07-22 13:05' | '2026.08.08') → 'YYYY.MM.DD'.
  static String _dateLabel(String createdAt) =>
      createdAt.length >= 10
          ? createdAt.substring(0, 10).replaceAll('-', '.')
          : createdAt;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F2),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Text(
                '리포트',
                style: TextStyle(
                  fontFamily: 'HumanBeomseokNeo',
                  fontSize: 28,
                  color: _brown,
                  fontWeight: FontWeight.w700,
                  fontVariations: [FontVariation('wght', 700)],
                ),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: ReportStore.instance,
                builder: (context, _) {
                  final reports = ReportStore.instance.reports;
                  // 저장된 리포트가 없으면(데모) 샘플을 보여준다.
                  if (reports.isEmpty) {
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      itemCount: 6,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, __) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.reportDetailV2),
                        child: const _ReportCard(
                          summary: '대화 내용 요약',
                          date: '2026.08.08',
                          percent: 60,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    itemCount: reports.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final r = reports[i];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.reportDetailV2,
                            arguments: r),
                        child: _ReportCard(
                          summary: r.headline.isEmpty ? '요약 없음' : r.headline,
                          date: _dateLabel(r.createdAt),
                          percent: (reportValence(r.emotions) * 100).round(),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            V2BottomNav(
              current: 2,
              onTap: (i) {
                if (i == 0) {
                  Navigator.of(context)
                      .pushNamedAndRemoveUntil(AppRoutes.homeV2, (r) => false);
                } else if (i == 1) {
                  Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.chatListV2);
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

class _ReportCard extends StatelessWidget {
  const _ReportCard(
      {required this.summary, required this.date, this.percent = 50});
  final String summary;
  final String date;
  final int percent; // 긍정도(0~100) — 배경 막대 채움 비율

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias, // 배경 막대가 둥근 모서리를 넘지 않도록
      child: Stack(
        children: [
          // 배경 막대: 긍정도만큼 메인 코랄로 채움(연하게, 좌→우 그라데이션).
          Positioned.fill(
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (percent.clamp(0, 100)) / 100,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x3DFF8E88), Color(0x1AFF8E88)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            // 누구와 했는지(페르소나)는 빼고, 대화 요약을 한 줄로 바로 보여준다.
            child: Row(
              children: [
          Expanded(
            child: Text(
              summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'HumanBeomseokNeo',
                fontSize: 15,
                color: ReportListV2Screen._brown,
                fontWeight: FontWeight.w700,
                fontVariations: [FontVariation('wght', 700)],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            date,
            style: const TextStyle(
              fontFamily: 'HumanBeomseokNeo',
              fontSize: 12,
              color: ReportListV2Screen._gray,
              fontWeight: FontWeight.w600,
              fontVariations: [FontVariation('wght', 600)],
            ),
          ),
                ],
              ),
            ),
          ],
        ),
      );
  }
}
