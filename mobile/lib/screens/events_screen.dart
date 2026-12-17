import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_state.dart';
import '../services/content_service.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final search = TextEditingController();
  late Future<List<Map<String, dynamic>>> future;
  bool? online;

  @override void initState() {
    super.initState();
    future = ContentService(context
        .read<AppState>()
        .api).events();
  }

  void reload() =>
      setState(() =>
      future = ContentService(context
          .read<AppState>()
          .api).events(q: search.text, online: online));

  @override void dispose() {
    search.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Discover events')),
          body: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: TextField(controller: search,
                    onSubmitted: (_) => reload(),
                    decoration: InputDecoration(
                        hintText: 'Search events, conferences, places...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none)))),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  FilterChip(label: const Text('All formats'),
                      selected: online == null,
                      onSelected: (_) {
                        online = null;
                        reload();
                      }),
                  const SizedBox(width: 8),
                  FilterChip(label: const Text('In person'),
                      selected: online == false,
                      onSelected: (_) {
                        online = false;
                        reload();
                      }),
                  const SizedBox(width: 8),
                  FilterChip(label: const Text('Online'),
                      selected: online == true,
                      onSelected: (_) {
                        online = true;
                        reload();
                      }),
                ])),
            Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
                future: future, builder: (c, s) {
              if (s.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (s.hasError)
                return Center(child: Text('Could not load events. ${s.error}'));
              final rows = s.data ?? [];
              if (rows.isEmpty) return const Center(child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text(
                      'No upcoming events found. Connect event providers or try different filters.',
                      textAlign: TextAlign.center)));
              return ListView.separated(padding: const EdgeInsets.all(20),
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (c, i) => _EventCard(event: rows[i]));
            }))
          ]));
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final Map<String, dynamic> event;

  @override Widget build(BuildContext context) {
    final date = DateTime.tryParse(event['starts_at']?.toString() ?? '')
        ?.toLocal();
    return Card(child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.event, color: Color(0xFF087F8C)),
            const SizedBox(width: 8),
            Text(date == null ? 'Date to be announced' : '${date.day}/${date
                .month}/${date.year} · ${date.hour.toString().padLeft(
                2, '0')}:${date.minute.toString().padLeft(2, '0')}')
          ]),
          const SizedBox(height: 10),
          Text(event['title']?.toString() ?? 'Event', style: Theme
              .of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold)),
          if(event['description'] != null)Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(event['description'].toString(), maxLines: 3,
                  overflow: TextOverflow.ellipsis)),
          const SizedBox(height: 8),
          Text([
            event['city'],
            event['country_code'],
            event['is_online'] == true ? 'Online' : null
          ].where((x) =>
          x != null && x
              .toString()
              .isNotEmpty).join(' · '), style: Theme
              .of(context)
              .textTheme
              .bodySmall)
        ])));
  }
}
