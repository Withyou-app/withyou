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

### STEP 2 완료 후 — 앱 전환 (이미 코드 반영됨 ✅)
배포가 끝나면 앱 `.env` 만 아래로 바꾸면 **자동으로 서버 경유**로 전환됩니다:
```
AI_PROVIDER=server
# OPENAI_API_KEY 줄은 삭제 (더 이상 앱에 두지 않음 — 서버 시크릿에만)
```
> 앱에는 이미 `ServerAiProvider` 가 들어가 있어, `AI_PROVIDER=server` + Supabase 연결이면
> `functions.invoke('chat', {systemPrompt, history})` 로 호출합니다. (화면/리포트 코드 그대로)
> 미배포 상태에선 `AI_PROVIDER=gpt` 로 두면 기존처럼 직접 호출로 동작합니다.

## STEP 3 — 남은 서버측 연동 (배포 후 제가 진행)
함수가 떠서 호출이 되면 이어서:
- 메시지/세션을 EAP 테이블에 저장(messages/sessions).
- 세션 완료 시 `complete_session()` 호출 → 기업 크레딧 실차감.
- 출력 안전검사(위험 응답 차단)를 함수에 추가.
- 선물 주문 확정 → `confirm_gift_order()` 배선.

→ **STEP 1·2 끝나면(또는 에러 나면) 알려주세요.** 바로 STEP 3 이어가겠습니다.

## 함수 구조 (참고)
```
supabase/functions/
  _shared/cors.ts      CORS/JSON 헬퍼
  _shared/prompts.ts   안전정책(서버 강제) + 선물마커 파싱
  chat/index.ts        인증 → [안전규칙+systemPrompt] → OpenAI → 선물마커 파싱 → 응답
```
앱측: `lib/services/ai/server_provider.dart` (+ `AI_PROVIDER=server` 선택 로직).
