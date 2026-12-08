/// 위기 상황에서 안내할 '검증된' 긴급 자원.
///
/// ⚠️ 매우 중요: 아래 전화번호는 출시 전 반드시 최신·정확성을 재확인할 것.
///   (109는 2024년 통합된 자살예방 상담 번호로 알려져 있으나 확인 필요)
/// 번호는 AI가 생성하지 않고 '앱'이 제공한다(안전 규칙: 허위 번호 금지).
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
