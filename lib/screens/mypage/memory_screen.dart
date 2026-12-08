import 'package:flutter/material.dart';
import '../../services/memory_store.dart';

/// 저장 메모리 관리 — AI가 기억하는 '나에 대한 것들'을 보고/추가/삭제한다.
class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  static const _bg = Color(0xFFFFF9F2);
  static const _brown = Color(0xFF90796A);
  static const _main = Color(0xFFFF8E88);
  static const _gray = Color(0xFFC4A4A4);
  static const _noread = Color(0xFFCBC0B4);

  TextStyle _neo(double size, Color c, {int w = 700}) => TextStyle(
        fontFamily: 'HumanBeomseokNeo',
        fontSize: size,
        color: c,
        height: 1.4,
        fontWeight: FontWeight.w700,
        fontVariations: [FontVariation('wght', w.toDouble())],
      );

  Future<void> _addDialog() async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFCF9),
        title: Text('메모리 추가', style: _neo(17, _brown)),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLength: 60,
          style: _neo(15, _brown, w: 600),
          decoration: InputDecoration(
            counterText: '',
            hintText: '예: 커피를 좋아함, 이직 준비 중',
            hintStyle: _neo(14, _noread, w: 600),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('취소', style: _neo(14, _gray)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
            child: Text('추가', style: _neo(14, _main)),
          ),
        ],
      ),
    );
    if (text != null && text.isNotEmpty) {
      await MemoryStore.instance.add(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: MemoryStore.instance,
          builder: (context, _) {
            final items = MemoryStore.instance.items;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const Icon(Icons.chevron_left,
                            size: 32, color: _brown),
                      ),
                      const SizedBox(width: 4),
                      Text('저장 메모리', style: _neo(24, _brown)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                  child: Text(
                    'AI가 기억하는 나에 대한 메모예요. 다음 대화에 자연스럽게 반영돼요.',
                    style: _neo(13, _gray, w: 600),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            '아직 저장된 메모리가 없어요.\n대화를 나누면 AI가 기억할 것을 모아둬요.',
                            textAlign: TextAlign.center,
                            style: _neo(14, _noread, w: 600),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) => _MemoryCard(
                            item: items[i],
                            onDelete: () => MemoryStore.instance.removeAt(i),
                          ),
                        ),
                ),
                // 추가 버튼
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: Material(
                      color: _main,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _addDialog,
                        child: Center(child: Text('메모리 추가', style: _neo(16, Colors.white))),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({required this.item, required this.onDelete});
  final MemoryItem item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.text,
              style: const TextStyle(
                fontFamily: 'HumanBeomseokNeo',
                fontSize: 15,
                height: 1.35,
                color: Color(0xFF6E5A4A),
                fontWeight: FontWeight.w600,
                fontVariations: [FontVariation('wght', 600)],
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDelete,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.close_rounded, size: 18, color: Color(0xFFCBB7A6)),
            ),
          ),
        ],
      ),
    );
  }
}
