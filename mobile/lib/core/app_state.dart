import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'session_store.dart';
class AppState extends ChangeNotifier{
 final SessionStore session=SessionStore();
 final ApiClient api=ApiClient();
 ThemeMode themeMode=ThemeMode.system;
 Locale locale=const Locale('en');
 bool get isSignedIn=>_signedIn;
 bool _signedIn=false;
 Future<void> load() async{
  final p=await SharedPreferences.getInstance();
  themeMode=switch(p.getString('wp_theme')){'light'=>ThemeMode.light,'dark'=>ThemeMode.dark,_=>ThemeMode.system};
  final lang=p.getString('wp_language')??'en';locale=Locale(lang);
  _signedIn=await session.accessToken!=null;
 }
 Future<void> setTheme(ThemeMode value) async{themeMode=value;(await SharedPreferences.getInstance()).setString('wp_theme',value.name);notifyListeners();}
 Future<void> setLanguage(String value) async{locale=Locale(value);(await SharedPreferences.getInstance()).setString('wp_language',value);notifyListeners();}
 void signedIn(){_signedIn=true;notifyListeners();}
 Future<void> signOut() async{await session.clear();_signedIn=false;notifyListeners();}
}
