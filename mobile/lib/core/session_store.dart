import 'package:shared_preferences/shared_preferences.dart';
class SessionStore {
 static const _access='wp_access',_refresh='wp_refresh';
 Future<String?> get accessToken async=>(await SharedPreferences.getInstance()).getString(_access);
 Future<String?> get refreshToken async=>(await SharedPreferences.getInstance()).getString(_refresh);
 Future<void> save(String access,String refresh) async{
  final p=await SharedPreferences.getInstance();await p.setString(_access,access);await p.setString(_refresh,refresh);
 }
 Future<void> clear() async{final p=await SharedPreferences.getInstance();await p.remove(_access);await p.remove(_refresh);}
}
