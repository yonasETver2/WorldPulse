import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_state.dart';
class SavedScreen extends StatefulWidget{const SavedScreen({super.key});@override State<SavedScreen> createState()=>_SavedScreenState();}
class _SavedScreenState extends State<SavedScreen>{
 late Future<List<Map<String,dynamic>>> future;
 @override void initState(){super.initState();future=load();}
 Future<List<Map<String,dynamic>>> load()=>context.read<AppState>().api.getList('/bookmarks',auth:true);
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Saved stories')),body:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(c,s){
  if(!context.read<AppState>().isSignedIn)return const Center(child:Text('Sign in to sync your saved stories.'));
  if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
  if(s.hasError)return Center(child:Text('Could not load saved items: ${s.error}'));
  final rows=s.data??[];if(rows.isEmpty)return const Center(child:Text('Your reading list is empty.'));
  return ListView.builder(itemCount:rows.length,itemBuilder:(c,i)=>ListTile(leading:const Icon(Icons.bookmark),title:Text(rows[i]['title']?.toString()??'Saved item'),subtitle:Text(rows[i]['item_type']?.toString()??'')));
 }));
}
