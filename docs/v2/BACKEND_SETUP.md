# withyou+ v2 — 백엔드 셋업 순서 (사용자 실행용)

> ⚠️ anon 키만으론 테이블 생성(DDL)·함수 배포가 불가해서, **아래 1·2는 직접 실행**이 필요합니다.
> 실행 후 에러/결과만 공유해주시면 제가 맞춰 수정합니다.

## STEP 1 — v2 EAP 스키마 적용 (Supabase SQL Editor)
1. Supabase 대시보드 → **SQL Editor**
2. `supabase/schema.sql` 실행 (v1, 이미 돼 있으면 생략)
3. `supabase/v2_eap_schema.sql` 전체 붙여넣고 **Run** (여러 번 실행해도 안전)
4. 결과: 기업/직원/세션/메시지/리포트/안전/상품/주문/원장 테이블 + 프라이버시 RLS + 선물 시드

> 완료 후 확인: `select count(*) from products;` → 10 이면 OK.

## STEP 2 — chat Edge Function 배포 (키를 서버로 이전)
전제: [Supabase CLI 설치](https://supabase.com/docs/guides/cli) + 로그인.
```bash
# 앱 폴더(C:\project\withyou\app)에서
supabase login                         # 최초 1회
supabase link --project-ref <프로젝트_ref>   # 대시보드 URL의 ref

# ★ 키를 서버 시크릿으로 (앱 .env 가 아니라 서버에만!)
supabase secrets set OPENAI_API_KEY=sk-...   # 본인 키
supabase secrets set OPENAI_MODEL=gpt-4o-mini

# 배포
supabase functions deploy chat
```
배포되면 함수 URL: `https://<ref>.functions.supabase.co/chat`

### 배포 후 보안 마무리
- 앱 `.env` 에서 **`OPENAI_API_KEY` 줄 삭제** (더 이상 앱에 두지 않음).
- `AI_PROVIDER=server` 로 바꿀 예정(아래 STEP 3에서 앱이 함수를 호출하도록 연결).

## STEP 3 — 앱 ↔ Edge Function 연결 (제가 코드로 진행)
- `AiProvider` 에 `ServerAiProvider` 추가 → `supabase.functions.invoke('chat', {persona, history, profile})` 호출.
- `AI_PROVIDER=server` 일 때 이 프로바이더 선택. (화면 코드는 그대로)
- 이어서: 메시지/세션 저장 + 세션 완료 시 `complete_session()` 크레딧 차감 + 출력 안전검사.

→ **STEP 1·2 끝나면 알려주세요.** 함수 URL/배포만 되면 STEP 3(앱 연결)부터 제가 바로 잇겠습니다.

## 함수 구조 (참고)
```
supabase/functions/
  _shared/cors.ts      CORS/JSON 헬퍼
  _shared/prompts.ts   페르소나+안전정책(서버 권위, 앱 ai_prompts 와 동일 유지)
  chat/index.ts        인증 → 프롬프트 구성 → OpenAI 호출 → 선물마커 파싱 → 응답
```
