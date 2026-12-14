/// 위기 상황에서 안내할 '검증된' 긴급 자원.
///
/// 번호는 AI가 생성하지 않고 '앱'이 제공한다(안전 규칙: 허위 번호 금지).
/// ⚠️ 번호 변경 시 반드시 공식 출처로 재확인할 것.
///
/// 검증(2026-12 확인):
///  • 자살예방 상담전화 109 — 2024-01-01 1393·1577-0199 등 통합, 24시간/365일
///    (보건복지부 https://www.129.go.kr/109 , korea.kr newsId=148921874)
///  • 정신건강 1577-0199 / 생명의전화 1588-9191 / 청소년 1388 / 여성긴급 1366 /
///    보건복지 129 / 응급 119 · 경찰 112 — 모두 24시간.
class CrisisResource {
  const CrisisResource({required this.name, required this.phone, this.note = ''});

  final String name;
  final String phone; // 전화 연결용. 비어 있으면(설정 전) 안내만.
  final String note;
}

/// 국가 긴급/상담 자원. ⚠️ 출시 전 번호 재확인.
const List<CrisisResource> kNationalCrisisResources = [
  CrisisResource(name: '자살예방 상담전화', phone: '109', note: '24시간'),
  CrisisResource(name: '정신건강 상담전화', phone: '1577-0199'),
  CrisisResource(name: '응급 — 생명이 위급할 때', phone: '119'),
];

/// 기업 EAP 전용 상담(임직원 복지). 기업별 설정값 — 지금은 placeholder.
/// TODO(기업연동): 기업 설정에서 실제 번호 주입.
const CrisisResource kEapCrisisResource = CrisisResource(
  name: '우리 회사 EAP 상담',
  phone: '', // 기업별 번호 설정 필요(placeholder)
  note: '기업 임직원 전용 상담(번호 설정 필요)',
);

// 고위험 발화 '감지'는 SafetyService.classify(text)==high 를 사용한다(중복 방지).

/// AI 시스템 프롬프트에 주입할 '검증된 자원' 블록(서버 prompts.ts 의 CRISIS_RESOURCES 와 동기화).
/// AI는 위기 상황에서 아래 번호만, 정확히 그대로 안내한다(임의 생성 금지).
String crisisResourcesForPrompt() {
  return '[검증된 긴급·상담 자원 — 위기 시 아래 번호만, 정확히 그대로 안내한다. 임의로 번호·기관·운영시간을 만들지 않는다]\n'
      '- 생명이 위급하거나 이미 다쳤을 때(응급): 119(구급), 112(경찰)\n'
      '- 자살예방 상담전화 109 (24시간)\n'
      '- 정신건강 상담전화 1577-0199 (24시간)\n'
      '- 생명의전화 1588-9191 (24시간)\n'
      '- 청소년 전화 1388 / 여성긴급전화 1366 / 보건복지상담 129';
}
