import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zulip/study_box/hub.dart';

void main() {
  testWidgets('Box registration fields accept text input', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      StudyBoxHubPage(backendInitialization: Future<void>.value()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ليس لديك حساب؟ إنشاء حساب جديد'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));

    const values = <String>[
      'اسم تجريبي',
      '@box_user',
      'box@example.com',
      'StrongPass123!',
    ];

    for (var index = 0; index < values.length; index++) {
      final field = tester.widget<TextField>(fields.at(index));
      expect(field.enabled, isTrue);
      expect(field.readOnly, isFalse);
      await tester.ensureVisible(fields.at(index));
      await tester.tap(fields.at(index));
      await tester.enterText(fields.at(index), values[index]);
      expect(field.controller!.text, values[index]);
    }
  });
}
