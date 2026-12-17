import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/article.dart';
class ArticleDetailScreen extends StatelessWidget{
 const ArticleDetailScreen({super.key,required this.article});final Article article;
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(article.source)),body:ListView(padding:const EdgeInsets.all(20),children:[
 if(article.imageUrl?.startsWith('http')==true)ClipRRect(borderRadius:BorderRadius.circular(18),child:CachedNetworkImage(imageUrl:article.imageUrl!,height:220,fit:BoxFit.cover)),
 const SizedBox(height:18),Text(article.category??'WORLD NEWS',style:Theme.of(context).textTheme.labelLarge?.copyWith(color:Theme.of(context).colorScheme.primary,fontWeight:FontWeight.bold)),
 const SizedBox(height:8),Text(article.title,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w900)),
 const SizedBox(height:12),Text(article.summary??'Open the original publisher for the full report.',style:Theme.of(context).textTheme.bodyLarge),
 const SizedBox(height:20),const Text('Original reporting',style:TextStyle(fontWeight:FontWeight.bold)),
 SelectableText(article.url,style:TextStyle(color:Theme.of(context).colorScheme.primary)),
 const SizedBox(height:16),const Text('WorldPulse provides source attribution and links to the original publisher. The summary is not a substitute for the original report.')
 ]));
}
