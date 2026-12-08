import 'package:flutter/material.dart';
import '../models/gift_v2.dart';

/// 선물 이미지 — imageUrl(상품 페이지에서 가져온 이미지) → 로컬 asset →
/// 상품명 placeholder 순으로 폴백한다. (쇼핑몰 핫링크 차단 시 자동 폴백)
class GiftImage extends StatelessWidget {
  const GiftImage({super.key, required this.gift, this.fit = BoxFit.cover});

  final GiftV2 gift;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (gift.imageUrl.isNotEmpty) {
      return Image.network(
        gift.imageUrl,
        fit: fit,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _loading(),
        errorBuilder: (_, __, ___) => _assetOrPlaceholder(),
      );
    }
    return _assetOrPlaceholder();
  }

  Widget _assetOrPlaceholder() {
    if (gift.asset.isEmpty) return _placeholder(gift.name);
    return Image.asset(
      gift.asset,
      fit: fit,
      errorBuilder: (_, __, ___) => _placeholder(gift.name),
    );
  }

  static Widget _loading() => const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: Color(0xFFD4BBA9)),
        ),
      );

  static Widget _placeholder(String name) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.image_outlined,
                size: 30, color: Color(0xFFD4BBA9)),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'HumanBeomseokNeo',
                  fontSize: 12,
                  color: Color(0xFFBBA089),
                  fontWeight: FontWeight.w700,
                  fontVariations: [FontVariation('wght', 700)],
                ),
              ),
            ),
          ],
        ),
      );
}
