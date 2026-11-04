import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:our_calendar/app/our_calendar_app.dart';

void main() {
  testWidgets('휴대폰 화면에서 공유 달력과 칭찬판을 전환할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const OurCalendarApp());

    expect(find.text('우리의 달력'), findsOneWidget);
    expect(find.text('공유 달력'), findsOneWidget);

    await tester.tap(find.text('칭찬 스티커'));
    await tester.pumpAndSettle();

    expect(find.text('나의 칭찬판'), findsOneWidget);
    expect(find.text('7 / 30'), findsOneWidget);

    await tester.tap(find.text('아내'));
    await tester.pumpAndSettle();

    expect(find.text('아내의 칭찬판'), findsOneWidget);
    expect(find.text('4 / 30'), findsOneWidget);
  });
}
