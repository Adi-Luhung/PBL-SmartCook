import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_text_styles.dart';
import '../../data/models.dart';

class RecipeReviewCard extends StatefulWidget {
  const RecipeReviewCard({
    super.key,
    required this.review,
    this.isOwner = false,
    this.displayName,
    this.onOptionsTap,
  });

  final RecipeReview review;
  final bool isOwner;
  final String? displayName;
  final VoidCallback? onOptionsTap;

  static String maskUsername(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'P****a';
    final words = trimmed.split(RegExp(r'\s+'));
    return words.map((word) {
      if (word.length <= 1) return word;
      if (word.length == 2) return '${word[0]}*';
      if (word.length == 3) return '${word[0]}*${word[2]}';
      final stars = word.length > 4 ? '****' : '***';
      return '${word[0]}$stars${word[word.length - 1]}';
    }).join(' ');
  }

  @override
  State<RecipeReviewCard> createState() => _RecipeReviewCardState();
}

class _RecipeReviewCardState extends State<RecipeReviewCard> {
  String _getInitials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'U';
    final parts = clean.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    final effectiveIsOwner = widget.isOwner ||
        (widget.review.userId != null &&
            currentUser != null &&
            widget.review.userId == currentUser.id);

    final rawName = widget.displayName ?? widget.review.userName;
    final name =
        effectiveIsOwner ? rawName : RecipeReviewCard.maskUsername(rawName);
    final initial = _getInitials(rawName);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFFA7F3D0),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF065F46),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.review.date,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (starIndex) => Icon(
                    starIndex < widget.review.rating.floor()
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 15,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ),
              if (effectiveIsOwner && widget.onOptionsTap != null) ...[
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: widget.onOptionsTap,
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (widget.review.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              widget.review.comment,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Color(0xFF334155),
                height: 1.45,
              ),
            ),
          ],
          if (widget.review.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.review.tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tag,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF065F46),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (widget.review.photoUrl != null &&
              widget.review.photoUrl!.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                widget.review.photoUrl!,
                height: 120,
                width: 160,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AddReviewBadge extends StatefulWidget {
  const AddReviewBadge({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<AddReviewBadge> createState() => _AddReviewBadgeState();
}

class _AddReviewBadgeState extends State<AddReviewBadge> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _pressed ? const Color(0xFF084E38) : const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _pressed ? const Color(0xFF084E38) : const Color(0xFF6EE7B7),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_rounded,
              size: 15,
              color: _pressed ? Colors.white : const Color(0xFF064E3B),
            ),
            const SizedBox(width: 3),
            Text(
              'Tambah Ulasan',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _pressed ? Colors.white : const Color(0xFF064E3B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
