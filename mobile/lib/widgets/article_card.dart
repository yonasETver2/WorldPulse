
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/article.dart';

class ArticleCard extends StatelessWidget {
  const ArticleCard({
    super.key,
    required this.article,
    this.onTap,
    this.onBookmark,
  });

  final Article article;
  final VoidCallback? onTap;
  final VoidCallback? onBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = article.publishedAt?.toLocal();

    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      elevation: theme.brightness == Brightness.dark ? 0 : 1,
      shadowColor: colors.shadow.withValues(alpha: 0.08),
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_hasValidImage)
              Stack(
                children: [
                  CachedNetworkImage(
                    imageUrl: article.imageUrl!,
                    width: double.infinity,
                    height: 205,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => _imagePlaceholder(context),
                    errorWidget: (context, url, error) =>
                        _imageErrorPlaceholder(context),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: _imageLabel(
                      context,
                      article.category ?? 'World',
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 10,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.48),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Save article',
                        onPressed: onBookmark,
                        icon: const Icon(
                          Icons.bookmark_add_outlined,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_hasValidImage)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _categoryLabel(context),
                    ),

                  Text(
                    article.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.32,
                      letterSpacing: -0.3,
                    ),
                  ),

                  if (article.summary?.trim().isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Text(
                        article.summary!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),

                  const SizedBox(height: 15),

                  Divider(
                    height: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.5),
                  ),

                  const SizedBox(height: 11),

                  Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor:
                            colors.primary.withValues(alpha: 0.10),
                        child: Icon(
                          Icons.public,
                          size: 16,
                          color: colors.primary,
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          article.source,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),

                      if (date != null) ...[
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${date.day}/${date.month}/${date.year}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],

                      if (!_hasValidImage)
                        IconButton(
                          tooltip: 'Save article',
                          onPressed: onBookmark,
                          icon: const Icon(Icons.bookmark_add_outlined),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasValidImage {
    final url = article.imageUrl;
    if (url == null || url.trim().isEmpty) return false;

    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Widget _imagePlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 205,
      color: colors.surfaceContainerHighest,
      child: Center(
        child: CircularProgressIndicator(
          color: colors.primary,
          strokeWidth: 2,
        ),
      ),
    );
  }

  Widget _imageErrorPlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 120,
      width: double.infinity,
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 36,
        color: colors.onSurfaceVariant,
      ),
    );
  }

  Widget _imageLabel(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _categoryLabel(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          Icons.circle,
          size: 8,
          color: colors.primary,
        ),
        const SizedBox(width: 7),
        Text(
          (article.category ?? 'World').toUpperCase(),
          style: TextStyle(
            color: colors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        if (article.countryCode?.isNotEmpty == true) ...[
          const SizedBox(width: 10),
          Text(
            article.countryCode!,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
