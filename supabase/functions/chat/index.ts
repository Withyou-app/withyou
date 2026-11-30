// ════════════════════════════════════════════════════════════════════════
//  Edge Function: chat — v2 AI 대화 (서버 경유)
//
//  목적(스펙 §3.13): API 키를 "서버에만" 두고, 페르소나+안전 프롬프트를 서버에서
//  구성해 LLM을 호출한다. 앱은 이 함수만 호출하므로 키가 앱 번들에 들어가지 않는다.
//
//  요청(POST, JSON):  { persona: '구나'|'고미'|'리미', history: [{role:'user'|'model', text}],
//                       profile?: { name?, jondaetmal?, bio?, humor? } }
//  응답(JSON):        { text, recommendGift, giftName }
//
//  배포:  supabase functions deploy chat
//  시크릿: supabase secrets set OPENAI_API_KEY=sk-... (앱 .env 에서는 제거)
//  TODO(스텝3): 메시지 저장 + 세션 완료 시 complete_session() 크레딧 차감 + 출력 안전검사
// ════════════════════════════════════════════════════════════════════════
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, json } from "../_shared/cors.ts";
import { buildSystemPrompt, extractGift } from "../_shared/prompts.ts";

interface Msg { role: "user" | "model"; text: string }

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);

  // ── 인증: 유효한 사용자만 호출 가능 (키 오남용 방지) ──
  const authHeader = req.headers.get("Authorization") ?? "";
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: authHeader } } },
  );
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return json({ error: "unauthorized" }, 401);

  // ── 입력 파싱 ──
  let body: { persona?: string; history?: Msg[]; profile?: Record<string, unknown> };
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid json" }, 400);
  }
  const persona = body.persona ?? "구나";
  const history = Array.isArray(body.history) ? body.history : [];
  if (history.length === 0) return json({ error: "empty history" }, 400);

  const systemPrompt = buildSystemPrompt(persona, {
    name: body.profile?.name as string | undefined,
    jondaetmal: body.profile?.jondaetmal as boolean | undefined,
    bio: body.profile?.bio as string | undefined,
    humor: body.profile?.humor as string | undefined,
  });

  // ── OpenAI 호출 (키는 서버 환경변수) ──
  const apiKey = Deno.env.get("OPENAI_API_KEY");
  if (!apiKey) return json({ error: "server missing OPENAI_API_KEY" }, 500);
  const model = Deno.env.get("OPENAI_MODEL") ?? "gpt-4o-mini";

  const messages = [
    { role: "system", content: systemPrompt },
    ...history.map((m) => ({
      role: m.role === "user" ? "user" : "assistant",
      content: m.text,
    })),
  ];

  let resp: Response;
  try {
    resp = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "authorization": `Bearer ${apiKey}`,
      },
      body: JSON.stringify({ model, messages, max_tokens: 500, temperature: 0.9 }),
    });
  } catch (_) {
    return json({ error: "upstream unreachable" }, 502);
  }
  if (!resp.ok) {
    return json({ error: `ai error ${resp.status}` }, 502);
  }

  const data = await resp.json();
  const raw: string = data?.choices?.[0]?.message?.content?.trim() ?? "";
  if (!raw) return json({ error: "empty reply" }, 502);

  // TODO(스텝3): 여기서 출력 안전검사(위험 응답 차단) 후 반환.
  return json(extractGift(raw));
});
