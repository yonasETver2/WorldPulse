import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_state.dart';
class AuthScreen extends StatefulWidget{const AuthScreen({super.key});@override State<AuthScreen> createState()=>_AuthScreenState();}
class _AuthScreenState extends State<AuthScreen>{
 final email=TextEditingController(),password=TextEditingController(),name=TextEditingController();bool register=false,busy=false;
 @override void dispose(){email.dispose();password.dispose();name.dispose();super.dispose();}
 Future<void> submit()async{
  setState(()=>busy=true);
  try{
   final state=context.read<AppState>();
   final data=await state.api.post(register?'/auth/register':'/auth/login',body:register?{'email':email.text.trim(),'password':password.text,'displayName':name.text.trim(),'language':state.locale.languageCode}:{'email':email.text.trim(),'password':password.text});
   await state.session.save(data['accessToken'] as String,data['refreshToken'] as String);state.signedIn();
   if(mounted)Navigator.pop(context);
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(register?'Create account':'Welcome back')),body:ListView(padding:const EdgeInsets.all(24),children:[
 const Icon(Icons.public,size:54,color:Color(0xFF087F8C)),const SizedBox(height:16),
 Text(register?'Join WorldPulse':'Sign in to WorldPulse',style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold)),
 const SizedBox(height:8),const Text('Browse freely. Sign in to sync bookmarks and preferences.'),
 const SizedBox(height:24),if(register)TextField(controller:name,decoration:const InputDecoration(labelText:'Display name',prefixIcon:Icon(Icons.person_outline))),
 const SizedBox(height:12),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email',prefixIcon:Icon(Icons.email_outlined))),
 const SizedBox(height:12),TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password',prefixIcon:Icon(Icons.lock_outline))),
 const SizedBox(height:20),FilledButton(onPressed:busy?null:submit,child:busy?const CircularProgressIndicator():Text(register?'Create account':'Sign in')),
 TextButton(onPressed:()=>setState(()=>register=!register),child:Text(register?'Already have an account? Sign in':'New to WorldPulse? Create an account'))
 ]));
}
