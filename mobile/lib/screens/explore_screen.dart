import 'package:flutter/material.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Explore')),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            Text('Explore the world', style: Theme
                .of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
                'Discover stories and public conversations by place, topic and source.'),
            const SizedBox(height: 18),
            const _Tile(Icons.public, 'Countries & regions',
                'Browse coverage from around the world'),
            const _Tile(Icons.trending_up, 'Social pulse',
                'Explore public trends from connected platforms'),
            const _Tile(Icons.source_outlined, 'Publishers & sources',
                'Discover reporting organizations'),
            const _Tile(Icons.map_outlined, 'Map discovery',
                'Location-based stories and gatherings'),
          ]));
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.title, this.subtitle);

  final IconData icon;
  final String title, subtitle;

  @override Widget build(BuildContext context) =>
      Card(child: ListTile(leading: CircleAvatar(child: Icon(icon)),
          title: Text(
              title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right)));
}
