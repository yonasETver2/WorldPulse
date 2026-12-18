class Article {
  const Article(
      {required this.id,
      required this.title,
      required this.source,
      required this.url,
      this.summary,
      this.imageUrl,
      this.category,
      this.countryCode,
      this.languageCode,
      this.publishedAt});

  final String id, title, source, url;
  final String? summary, imageUrl, category, countryCode, languageCode;
  final DateTime? publishedAt;

  factory Article.fromJson(Map<String, dynamic> j) => Article(
      id: j['id'].toString(),
      title: j['title'] as String? ?? 'Untitled story',
      source: j['source_name'] as String? ?? 'Unknown source',
      url: j['canonical_url'] as String? ?? '',
      summary: j['summary'] as String?,
      imageUrl: j['image_url'] as String?,
      category: j['category'] as String?,
      countryCode: j['country_code'] as String?,
      languageCode: j['language_code'] as String?,
      publishedAt: DateTime.tryParse(j['published_at']?.toString() ?? ''));
}
