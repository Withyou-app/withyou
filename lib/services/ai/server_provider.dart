import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;
import '../backend/supabase_service.dart';
import 'ai_types.dart';
import 'gemini_provider.dart' show AiException;

/// AI 호출을 Supabase Edge Function `chat` 경유로 처리하는 프로바이더.
///
/// API 키를 앱에 두지 않고 서버에서만 사용한다(스펙 §3.13). 서버가 안전규칙을
/// 강제로 선두에 삽입한 뒤 LLM을 호출한다. 화면/`AiService` 코드는 그대로.
///
/// 활성 조건: `.env` 의 `AI_PROVIDER=server` + Supabase 연결(`BACKEND=supabase`).
/// 함수 미배포/미연결이면 호출이 실패하므로, 배포 전에는 기존 provider 를 쓴다.
class ServerAiProvider implements AiProvider {
  @override
  bool get isLive => SupabaseService.instance.enabled;

  @override
  Future<AiReply> generate({
    required String systemPrompt,
    required List<AiMessage> history,
  }) async {
    try {
      final res = await SupabaseService.instance.client.functions.invoke(
        'chat',
        body: {
          'systemPrompt': systemPrompt,
          'history': history
              .map((m) => {
                    'role': m.role == AiRole.user ? 'user' : 'model',
                    'text': m.text,
                  })
              .toList(),
        },
      );
      final data = res.data;
      if (data is Map) {
        final text = (data['text'] as String?)?.trim() ?? '';
        if (text.isEmpty) throw AiException('답변이 비어 있어요');
        return AiReply(
          text: text,
          recommendGift: data['recommendGift'] == true,
          giftName: data['giftName'] as String?,
        );
      }
      throw AiException('AI 응답 형식 오류');
    } on FunctionException catch (e) {
      throw AiException('AI 응답 오류 (${e.status})');
    }
  }
}
