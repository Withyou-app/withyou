import 'package:flutter/material.dart';
import '../services/lock_service.dart';

/// 대화 잠금 비밀번호 관련 공용 다이얼로그.
/// - [showManageLockPasswordDialog] : 설정에서 설정/변경/삭제
/// - [promptLockPassword] : 잠긴 대화 입장/해제 시 비밀번호 확인

const _bg = Color(0xFFFFFCF9);
const _brown = Color(0xFF90796A);
const _main = Color(0xFFFF8E88);
const _hint = Color(0xFFD4BBA9);

TextStyle _neo(double size, Color c, {int w = 700}) => TextStyle(
      fontFamily: 'HumanBeomseokNeo',
      fontSize: size,
      color: c,
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('wght', w.toDouble())],
    );

Widget _pwField(TextEditingController c, String hint, {bool autofocus = false}) =>
    TextField(
      controller: c,
      obscureText: true,
      autofocus: autofocus,
      style: _neo(15, _brown),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: _neo(15, _hint, w: 600),
      ),
    );

/// 설정에서 호출: 비밀번호가 없으면 설정, 있으면 변경/삭제.
Future<void> showManageLockPasswordDialog(BuildContext context) async {
  final has = await LockService.instance.hasPassword();
  if (!context.mounted) return;
  if (has) {
    await _changeOrRemove(context);
  } else {
    await _setNew(context);
  }
}

Future<void> _setNew(BuildContext context) async {
  final pw = TextEditingController();
  final confirm = TextEditingController();
  String? err;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: _bg,
        title: Text('대화 잠금 비밀번호 설정', style: _neo(17, _brown)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pwField(pw, '새 비밀번호(4자 이상)', autofocus: true),
            const SizedBox(height: 10),
            _pwField(confirm, '비밀번호 확인'),
            if (err != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(err!, style: _neo(12, _main, w: 600)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('취소', style: _neo(14, _hint)),
          ),
          TextButton(
            onPressed: () async {
              final a = pw.text.trim(), b = confirm.text.trim();
              if (a.length < 4) {
                setS(() => err = '4자 이상으로 설정해주세요');
                return;
              }
              if (a != b) {
                setS(() => err = '비밀번호가 일치하지 않아요');
                return;
              }
              await LockService.instance.setPassword(a);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('저장', style: _neo(14, _main)),
          ),
        ],
      ),
    ),
  );
}

Future<void> _changeOrRemove(BuildContext context) async {
  final cur = TextEditingController();
  final pw = TextEditingController();
  final confirm = TextEditingController();
  String? err;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: _bg,
        title: Text('대화 잠금 비밀번호 변경', style: _neo(17, _brown)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pwField(cur, '현재 비밀번호', autofocus: true),
            const SizedBox(height: 10),
            _pwField(pw, '새 비밀번호(4자 이상)'),
            const SizedBox(height: 10),
            _pwField(confirm, '새 비밀번호 확인'),
            if (err != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(err!, style: _neo(12, _main, w: 600)),
              ),
            ],
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () async {
                  if (!await LockService.instance.verify(cur.text.trim())) {
                    setS(() => err = '현재 비밀번호가 맞지 않아요');
                    return;
                  }
                  await LockService.instance.clearPassword();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text('잠금 비밀번호 삭제', style: _neo(13, _hint, w: 600)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('취소', style: _neo(14, _hint)),
          ),
          TextButton(
            onPressed: () async {
              if (!await LockService.instance.verify(cur.text.trim())) {
                setS(() => err = '현재 비밀번호가 맞지 않아요');
                return;
              }
              final a = pw.text.trim(), b = confirm.text.trim();
              if (a.length < 4) {
                setS(() => err = '새 비밀번호는 4자 이상이어야 해요');
                return;
              }
              if (a != b) {
                setS(() => err = '새 비밀번호가 일치하지 않아요');
                return;
              }
              await LockService.instance.setPassword(a);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('변경', style: _neo(14, _main)),
          ),
        ],
      ),
    ),
  );
}

/// 잠긴 대화 입장/해제 시 비밀번호 확인. 성공하면 true.
Future<bool> promptLockPassword(BuildContext context,
    {String title = '잠긴 대화예요'}) async {
  final pw = TextEditingController();
  String? err;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: _bg,
        title: Text(title, style: _neo(17, _brown)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pwField(pw, '비밀번호 입력', autofocus: true),
            if (err != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(err!, style: _neo(12, _main, w: 600)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('취소', style: _neo(14, _hint)),
          ),
          TextButton(
            onPressed: () async {
              if (await LockService.instance.verify(pw.text.trim())) {
                if (ctx.mounted) Navigator.pop(ctx, true);
              } else {
                setS(() => err = '비밀번호가 맞지 않아요');
              }
            },
            child: Text('확인', style: _neo(14, _main)),
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}
