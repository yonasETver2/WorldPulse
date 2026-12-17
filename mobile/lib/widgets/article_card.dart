import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/article.dart';
class ArticleCard extends StatelessWidget{
 const ArticleCard({super.key,required this.article,this.onTap,this.onBookmark});final Article article;final VoidCallback? onTap,onBookmark;
 @override Widget build(BuildContext context){
  final t=Theme.of(context);final dt=article.publishedAt?.toLocal();
  return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   if(article.imageUrl?.startsWith('http')==true)CachedNetworkImage(imageUrl:article.imageUrl!,height:185,width:double.infinity,fit:BoxFit.cover,placeholder:(_,__)=>const SizedBox(height:185,child:Center(child:CircularProgressIndicator())),errorWidget:(_,__,___)=>const SizedBox(height:80,child:Icon(Icons.image_not_supported_outlined))),
   Padding(padding:const EdgeInsets.fromLTRB(16,14,16,12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Wrap(spacing:6,children:[if(article.category!=null)Chip(visualDensity:VisualDensity.compact,label:Text(article.category!),padding:EdgeInsets.zero),if(article.countryCode!=null)Chip(visualDensity:VisualDensity.compact,label:Text(article.countryCode!),padding:EdgeInsets.zero)]),
    Text(article.title,style:t.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800,height:1.25)),
    if(article.summary?.isNotEmpty==true)Padding(padding:const EdgeInsets.only(top:8),child:Text(article.summary!,maxLines:3,overflow:TextOverflow.ellipsis,style:t.textTheme.bodyMedium?.copyWith(color:t.colorScheme.onSurfaceVariant))),
    Row(children:[Expanded(child:Text(article.source,style:t.textTheme.labelMedium?.copyWith(fontWeight:FontWeight.bold),maxLines:1,overflow:TextOverflow.ellipsis)),Text(dt==null?'': '${dt.day}/${dt.month}/${dt.year}',style:t.textTheme.labelSmall),IconButton(onPressed:onBookmark,icon:const Icon(Icons.bookmark_add_outlined,size:20))])
   ]))
  ])));
 }
}
