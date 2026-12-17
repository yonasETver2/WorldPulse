import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'events_screen.dart';
import 'saved_screen.dart';
import 'profile_screen.dart';
class AppShell extends StatefulWidget{const AppShell({super.key});@override State<AppShell> createState()=>_AppShellState();}
class _AppShellState extends State<AppShell>{
 int index=0;final pages=const [HomeScreen(),ExploreScreen(),EventsScreen(),SavedScreen(),ProfileScreen()];
 @override Widget build(BuildContext context){final l=AppLocalizations.of(context)!;return Scaffold(
  body:IndexedStack(index:index,children:pages),
  bottomNavigationBar:NavigationBar(selectedIndex:index,onDestinationSelected:(v)=>setState(()=>index=v),destinations:[
   NavigationDestination(icon:const Icon(Icons.home_outlined),selectedIcon:const Icon(Icons.home),label:l.home),
   NavigationDestination(icon:const Icon(Icons.explore_outlined),selectedIcon:const Icon(Icons.explore),label:l.explore),
   NavigationDestination(icon:const Icon(Icons.calendar_month_outlined),selectedIcon:const Icon(Icons.calendar_month),label:l.events),
   NavigationDestination(icon:const Icon(Icons.bookmark_border),selectedIcon:const Icon(Icons.bookmark),label:l.saved),
   NavigationDestination(icon:const Icon(Icons.person_outline),selectedIcon:const Icon(Icons.person),label:l.profile),
  ]));}
}
