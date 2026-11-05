import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_hearing_app/app/app.dart';
import 'package:mobile_hearing_app/core/services/global_settings.dart';
import 'package:mobile_hearing_app/core/storage/storage_manager.dart';
import 'package:mobile_hearing_app/features/results/presentation/clinical_audiogram_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    StorageManager.prefs = await SharedPreferences.getInstance();
    GlobalSettings.userName.value = 'User Name';
    GlobalSettings.userEmail.value = 'user@example.com';
    GlobalSettings.language.value = 'English';
    globalTestHistory = [];
  });

  Future<void> login(WidgetTester tester) async {
    await tester.pumpWidget(const HearingTestApp());
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
  }

  testWidgets('demo login preserves both existing assessment choices', (
    tester,
  ) async {
    await login(tester);
    expect(find.text('Standard Audiometry'), findsOneWidget);
    expect(find.text('FS Test Battery'), findsOneWidget);
    expect(find.text('Test History'), findsOneWidget);
    expect(find.text('My Profile'), findsOneWidget);
  });

  testWidgets('signup route still reaches the dashboard', (tester) async {
    await tester.pumpWidget(const HearingTestApp());
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Sign Up'), findsOneWidget);
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Standard Audiometry'), findsOneWidget);
  });

  testWidgets('profile saves local preferences and logout returns to login', (
    tester,
  ) async {
    await login(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Demo User');
    await tester.enterText(find.byType(TextFormField).last, 'demo@example.com');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(StorageManager.prefs.getString('userName'), 'Demo User');
    expect(StorageManager.prefs.getString('userEmail'), 'demo@example.com');
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets(
    'history opens a saved synthetic result, report and dashboard exit',
    (tester) async {
      // Synthetic fixture only: no participant data or database plugin required.
      globalTestHistory = [
        {
          'type': 'standard',
          'date': 'Nov 5, 2026',
          'score': 60,
          'status': 'Hearing Loss',
          'ptaLeft': 30,
          'ptaRight': 40,
          'left': <String, dynamic>{'1000': 0.3},
          'right': <String, dynamic>{'1000': 0.4},
          'nb_left': <String, dynamic>{},
          'nb_right': <String, dynamic>{},
        },
      ];
      await login(tester);
      await tester.tap(find.text('Test History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nov 5, 2026'));
      await tester.pumpAndSettle();
      expect(find.text('60'), findsOneWidget);
      await tester.tap(find.text('View Clinical Report'));
      await tester.pumpAndSettle();
      expect(find.text('Frequency Breakdown'), findsOneWidget);
      expect(find.text('30 dB'), findsOneWidget);
      expect(find.text('40 dB'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(find.text('Test History'), findsNWidgets(2));
      expect(find.text('Nov 5, 2026'), findsOneWidget);
    },
  );

  testWidgets('FS report keeps narrowband minus notched difference', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ClinicalAudiogramScreen(
          data: {
            'type': 'fs_test',
            'left': <String, dynamic>{'1000': 0.5},
            'right': <String, dynamic>{'1000': 0.45},
            'nb_left': <String, dynamic>{'1000': 0.8},
            'nb_right': <String, dynamic>{'1000': 0.8},
          },
        ),
      ),
    );
    expect(find.text('Frequency Selectivity (FS) Score'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
  });
}
