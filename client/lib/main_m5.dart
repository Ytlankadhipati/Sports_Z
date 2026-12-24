import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'core/config/api_config.dart';
import 'features/performance/data/m5_repository.dart';
import 'features/performance/presentation/performance_screen.dart';
import 'features/achievements/presentation/achievements_screen.dart';
import 'features/media/presentation/media_gallery_screen.dart';
import 'features/documents/presentation/documents_screen.dart';
import 'features/verification/presentation/verification_screen.dart';
import 'shared/theme/app_theme.dart';

void main() {
  M5Repository.demoDio=Dio(BaseOptions(baseUrl:'${ApiConfig.baseUrl}/v1',headers:{'X-Demo-User':'athlete'},connectTimeout:const Duration(seconds:10),receiveTimeout:const Duration(minutes:2)));
  runApp(MaterialApp(title:'SportsZ M5 local demo',theme:AppTheme.light,home:const M5DemoHome()));
}
class M5DemoHome extends StatelessWidget {
  const M5DemoHome({super.key});
  @override Widget build(BuildContext context) => Scaffold(appBar:AppBar(title:const Text('SportsZ · Member 5')),body:ListView(padding:const EdgeInsets.all(20),children:[
    const Text('LOCAL DEMO • Synthetic data only',style:TextStyle(color:AppColors.deepAccent,fontWeight:FontWeight.bold)),
    const Text('Records reset when the server stops. Do not upload real identity or medical documents.'),
    const SizedBox(height:16),
    for(final entry in <(String,IconData,Widget)>[('Performance & metric history',Icons.timer,const PerformanceScreen()),('Achievements',Icons.emoji_events,const AchievementsScreen()),('Media & evidence',Icons.video_library,const MediaGalleryScreen()),('Documents',Icons.description,const DocumentsScreen()),('Verification centre',Icons.verified_user,const VerificationScreen())])
      Card(child:ListTile(leading:Icon(entry.$2,color:AppColors.gold),title:Text(entry.$1),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>entry.$3)))),
    const Padding(padding:EdgeInsets.all(12),child:Text('Example metric: sport athletics, metric 100m_time, unit s, value 12.5.')),
  ]));
}
