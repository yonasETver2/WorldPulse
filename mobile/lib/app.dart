import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/app_state.dart';
import 'l10n/app_localizations.dart';
import 'screens/app_shell.dart';

class WorldPulseApp extends StatefulWidget{
 const WorldPulseApp({super.key});
 @override State<WorldPulseApp> createState()=>_WorldPulseAppState();
}
class _WorldPulseAppState extends State<WorldPulseApp>{
 final state=AppState();
 @override void initState(){super.initState();state.load().then((_) {if(mounted)setState((){});});}
 @override void dispose(){state.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>ChangeNotifierProvider.value(
  value:state,
  child:Consumer<AppState>(builder:(context,s,_)=>MaterialApp(
   title:'WorldPulse',debugShowCheckedModeBanner:false,
   locale:s.locale,supportedLocales:const [Locale('en'),Locale('am'),Locale('om')],
   localizationsDelegates:const [AppLocalizations.delegate,GlobalMaterialLocalizations.delegate,GlobalWidgetsLocalizations.delegate,GlobalCupertinoLocalizations.delegate],
   themeMode:s.themeMode,
   theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF087F8C)),scaffoldBackgroundColor:const Color(0xFFF5F8FA),cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20)))),
   darkTheme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF19A9A2),brightness:Brightness.dark),cardTheme:CardThemeData(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20)))),
   home:const AppShell(),
  )),
 );
}
