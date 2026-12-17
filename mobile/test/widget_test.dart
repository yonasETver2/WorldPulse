import 'package:flutter_test/flutter_test.dart';
import 'package:worldpulse/app.dart';
void main(){testWidgets('WorldPulse app builds', (tester) async {await tester.pumpWidget(const WorldPulseApp());await tester.pump();expect(find.text('WorldPulse'),findsWidgets);});}
