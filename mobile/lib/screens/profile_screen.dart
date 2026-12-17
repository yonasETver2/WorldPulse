import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_state.dart';
import 'auth_screen.dart';
class ProfileScreen extends StatelessWidget{const ProfileScreen({super.key});
 @override Widget build(BuildContext context){final s=context.watch<AppState>();return Scaffold(appBar:AppBar(title:const Text('Your WorldPulse')),body:ListView(padding:const EdgeInsets.all(20),children:[
 Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person_outline)),title:Text(s.isSignedIn?'Your account':'Browsing as guest'),subtitle:Text(s.isSignedIn?'Your saved stories and preferences sync here.':'Sign in to sync your reading list.'),trailing:!s.isSignedIn?FilledButton.tonal(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthScreen())),child:const Text('Sign in')):null)),
 const SizedBox(height:16),Text('Appearance',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
 SegmentedButton<ThemeMode>(segments:const [ButtonSegment(value:ThemeMode.system,label:Text('System'),icon:Icon(Icons.brightness_auto)),ButtonSegment(value:ThemeMode.light,label:Text('Light'),icon:Icon(Icons.light_mode)),ButtonSegment(value:ThemeMode.dark,label:Text('Dark'),icon:Icon(Icons.dark_mode))],selected:{s.themeMode},onSelectionChanged:(v)=>s.setTheme(v.first)),
 const SizedBox(height:22),Text('Language',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
 DropdownButtonFormField<String>(value:s.locale.languageCode,decoration:const InputDecoration(border:OutlineInputBorder()),items:const [DropdownMenuItem(value:'en',child:Text('English')),DropdownMenuItem(value:'am',child:Text('አማርኛ')),DropdownMenuItem(value:'om',child:Text('Afaan Oromoo'))],onChanged:(v){if(v!=null)s.setLanguage(v);}),
 const SizedBox(height:20),const ListTile(leading:Icon(Icons.interests_outlined),title:Text('Followed topics and countries'),subtitle:Text('Personalization preferences — next module')),
 const ListTile(leading:Icon(Icons.privacy_tip_outlined),title:Text('Privacy and data controls')),
 if(s.isSignedIn)ListTile(leading:const Icon(Icons.logout),title:const Text('Sign out'),onTap:()=>s.signOut()),
 ]));}
}
