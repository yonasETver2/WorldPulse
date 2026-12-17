import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_state.dart';
import '../l10n/app_localizations.dart';
import '../models/article.dart';
import '../services/content_service.dart';
import '../widgets/article_card.dart';
import 'article_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final search = TextEditingController();
  String category = 'All', sort = 'latest', country = '', language = '';
  late Future<List<Article>> future;

  @override
  void initState() {
    super.initState();
    future = ContentService(context.read<AppState>().api).feed();
  }

  void reload() {
    setState(() => future = ContentService(context.read<AppState>().api).feed(
        q: search.text,
        category: category,
        country: country.isEmpty ? null : country,
        language: language.isEmpty ? null : language,
        sort: sort));
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = Theme.of(context);
    final cats = [
      'All',
      'Politics',
      'Business',
      'Technology',
      'Health',
      'Sports',
      'Education',
      'Culture'
    ];
    return SafeArea(
        child: RefreshIndicator(
            onRefresh: () async => reload(),
            child: CustomScrollView(slivers: [
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  sliver: SliverToBoxAdapter(
                      child: Row(children: [
                    Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            color: t.colorScheme.primary,
                            borderRadius: BorderRadius.circular(15)),
                        child: const Icon(Icons.public, color: Colors.white)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('WorldPulse',
                              style: t.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900)),
                          Text(l.globalDiscovery,
                              style: t.textTheme.bodySmall?.copyWith(
                                  color: t.colorScheme.onSurfaceVariant))
                        ])),
                    IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.notifications_none_rounded))
                  ]))),
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  sliver: SliverToBoxAdapter(
                      child: TextField(
                          controller: search,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => reload(),
                          decoration: InputDecoration(
                              hintText: l.searchHint,
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: IconButton(
                                  onPressed: () => _showFilters(context),
                                  icon: const Icon(Icons.tune)),
                              filled: true,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide.none))))),
              SliverToBoxAdapter(
                  child: SizedBox(
                      height: 44,
                      child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          scrollDirection: Axis.horizontal,
                          itemCount: cats.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 7),
                          itemBuilder: (c, i) => ChoiceChip(
                              label: Text(cats[i]),
                              selected: category == cats[i],
                              onSelected: (_) {
                                category = cats[i];
                                reload();
                              })))),
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  sliver: SliverToBoxAdapter(
                      child: Row(children: [
                    Expanded(
                        child: Text(l.latestStories,
                            style: t.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800))),
                    PopupMenuButton<String>(
                        onSelected: (v) {
                          sort = v;
                          reload();
                        },
                        itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'latest', child: Text('Latest first')),
                              PopupMenuItem(
                                  value: 'oldest', child: Text('Oldest first'))
                            ],
                        child: const Row(
                            children: [Icon(Icons.sort), Text('Sort')]))
                  ]))),
              FutureBuilder<List<Article>>(
                  future: future,
                  builder: (c, s) {
                    if (s.connectionState == ConnectionState.waiting)
                      return const SliverFillRemaining(
                          child: Center(child: CircularProgressIndicator()));
                    if (s.hasError)
                      return SliverFillRemaining(
                          child: _StateView(
                              icon: Icons.cloud_off_outlined,
                              title: l.feedError,
                              message: l.tryConnection,
                              action: FilledButton.tonal(
                                  onPressed: reload, child: Text(l.retry))));
                    final items = s.data ?? [];
                    if (items.isEmpty)
                      return SliverFillRemaining(
                          child: _StateView(
                              icon: Icons.newspaper_outlined,
                              title: l.noStories,
                              message: l.changeFilters));
                    return SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        sliver: SliverList.separated(
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (c, i) => ArticleCard(
                                article: items[i],
                                onTap: () => Navigator.push(
                                    c,
                                    MaterialPageRoute(
                                        builder: (_) => ArticleDetailScreen(
                                            article: items[i]))),
                                onBookmark: () =>
                                    _bookmark(context, items[i]))));
                  })
            ])));
  }

  Future<void> _bookmark(BuildContext context, Article a) async {
    final state = context.read<AppState>();
    if (!state.isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in to save stories.')));
      return;
    }
    try {
      await state.api.post('/bookmarks',
          auth: true, body: {'itemType': 'article', 'itemId': a.id});
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Story saved.')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _showFilters(BuildContext context) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Refine your feed',
                      style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextField(
                      decoration: const InputDecoration(
                          labelText: 'Country code (e.g. ET, US)',
                          prefixIcon: Icon(Icons.public)),
                      onChanged: (v) => country = v.trim().toUpperCase()),
                  const SizedBox(height: 12),
                  TextField(
                      decoration: const InputDecoration(
                          labelText: 'Language code (e.g. en, am, om)',
                          prefixIcon: Icon(Icons.language)),
                      onChanged: (v) => language = v.trim()),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        reload();
                      },
                      child: const Text('Apply filters'))
                ])));
  }
}

class _StateView extends StatelessWidget {
  const _StateView(
      {required this.icon,
      required this.title,
      required this.message,
      this.action});

  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 14), action!]
          ])));
}
