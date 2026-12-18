import '../core/api_client.dart';
import '../models/article.dart';

class ContentService {
  ContentService(this.api);

  final ApiClient api;

  Future<List<Article>> feed(
      {String? q,
      String? category,
      String? country,
      String? language,
      String sort = 'latest'}) async {
    final p = <String, String>{'sort': sort, 'limit': '30'};
    if (q?.trim().isNotEmpty == true) p['q'] = q!.trim();
    if (category != null && category != 'All') p['category'] = category;
    if (country?.isNotEmpty == true) p['country'] = country!;
    if (language?.isNotEmpty == true) p['language'] = language!;
    return (await api.getList('/feed', query: p))
        .map(Article.fromJson)
        .toList();
  }

  Future<List<Map<String, dynamic>>> events(
      {String? q, String? country, bool? online}) async {
    final p = <String, String>{'limit': '30'};
    if (q?.trim().isNotEmpty == true) p['q'] = q!.trim();
    if (country?.isNotEmpty == true) p['country'] = country!;
    if (online != null) p['online'] = online.toString();
    return api.getList('/events', query: p);
  }
}
