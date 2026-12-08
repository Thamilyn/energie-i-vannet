import 'package:energien_i_vannet/exploration_screen.dart';
import 'package:energien_i_vannet/main.dart';
import 'package:energien_i_vannet/video_player_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> start(WidgetTester tester, Locale locale) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> navigate(WidgetTester tester, String label) =>
      tap(tester, find.widgetWithText(NavigationDestination, label));

  testWidgets('The three destinations and avatar match the mobile layout', (
    tester,
  ) async {
    await start(tester, const Locale('en'));
    expect(find.text('Energien i vannet'), findsOneWidget);
    expect(find.text('Start learning'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.byTooltip('Profile'), findsOneWidget);
    expect(find.text('Challenges'), findsNothing);

    await navigate(tester, 'Modules');
    expect(find.text('Water and energy'), findsOneWidget);
    expect(find.text('Practice with assistant'), findsOneWidget);

    await navigate(tester, 'My Progress');
    expect(find.text('0 of 4 activities completed'), findsOneWidget);
    expect(find.text('Pending'), findsNWidgets(4));
    await tester.scrollUntilVisible(find.text('Badges'), 160);
    expect(
      find.text('Complete all activities to earn this badge.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Visiting all four zones updates progress once and back returns to Modules',
    (tester) async {
      await start(tester, const Locale('en'));
      await navigate(tester, 'Modules');
      await tap(tester, find.text('How does it work?'));
      expect(find.byType(ExplorationScreen), findsOneWidget);
      expect(find.text('The water’s journey'), findsOneWidget);

      for (final name in [
        'Distribution channels',
        'Water intake',
        'Turbines',
        'Outlet',
        'Outlet',
      ]) {
        await tap(tester, find.text(name));
        expect(find.byType(AlertDialog), findsOneWidget);
        await tap(tester, find.text('Close'));
      }
      expect(find.text('4 of 4 zones explored'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('How does it work?'), findsOneWidget);
      expect(find.text('1 of 4 activities completed'), findsOneWidget);
    },
  );

  testWidgets(
    'Home opens the bundled video and Android back preserves the current destination',
    (tester) async {
      await start(tester, const Locale('nb'));
      await tap(tester, find.text('Begynn å lære'));

      final screen = find.byType(VideoPlayerScreen);
      expect(
        tester.widget<VideoPlayerScreen>(screen).assetPath,
        'assets/20261012_165451.mp4',
      );
      expect(find.widgetWithText(AppBar, '20261012 165451'), findsOneWidget);
      expect(
        find.text('Åpne appen i nettleseren for å spille av videoen.'),
        findsOneWidget,
      );

      await tap(tester, find.byType(BackButton));
      expect(screen, findsNothing);
      expect(find.text('Begynn å lære'), findsOneWidget);
      await navigate(tester, 'Moduler');
      await tap(tester, find.text('Video 1'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hvordan fungerer det?'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.windows}),
  );

  testWidgets(
    'The quiz accepts a retry and guided practice accepts revisions',
    (tester) async {
      await start(tester, const Locale('en'));
      await navigate(tester, 'Modules');

      await tap(tester, find.text('Quiz 1'));
      await tap(tester, find.text('The water heats the turbine.'));
      await tap(tester, find.text('Check answer'));
      expect(find.textContaining('Try again.'), findsOneWidget);
      await tap(tester, find.text('Moving water pushes the turbine blades.'));
      await tap(tester, find.text('Check answer'));
      await tap(tester, find.text('Finish quiz'));

      await tap(tester, find.text('Practice with assistant'));
      final send = find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Send answer',
      );
      expect(tester.widget<IconButton>(send).onPressed, isNull);
      const answer = 'The moving water pushes the blades around.';
      await tester.enterText(find.byType(TextField), answer);
      await tester.pumpAndSettle();
      await tap(tester, send);
      expect(find.text(answer), findsOneWidget);
      expect(find.text('Self-check'), findsOneWidget);
      await tap(tester, find.text('Edit answer'));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        answer,
      );
      await tap(tester, send);
      await tap(tester, find.text('Finish practice'));

      await navigate(tester, 'My Progress');
      expect(find.text('2 of 4 activities completed'), findsOneWidget);
      expect(find.text('Pending'), findsNWidgets(2));
    },
  );

  testWidgets(
    'The avatar opens Profile, and language changes preserve the tab',
    (tester) async {
      await start(tester, const Locale('en'));
      await navigate(tester, 'Modules');
      await tap(tester, find.byTooltip('Profile'));
      expect(find.text('Language'), findsOneWidget);

      await tap(tester, find.text('Norsk bokmål'));
      expect(find.text('Språk'), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text('Hvordan fungerer det?'), findsOneWidget);
      await tap(tester, find.byTooltip('Profil'));
      await tap(tester, find.text('English'));
      tester.binding.platformDispatcher.localesTestValue = [const Locale('nb')];
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      await tap(tester, find.text('Device language'));
      expect(find.text('Språk'), findsOneWidget);
      await tap(tester, find.byType(BackButton));

      tester.binding.platformDispatcher.localesTestValue = [const Locale('fr')];
      await tester.pumpAndSettle();
      expect(find.text('How does it work?'), findsOneWidget);
    },
  );

  testWidgets(
    'Navigation and content fit a narrow mobile screen with larger text',
    (tester) async {
      await start(tester, const Locale('nb'));
      tester.view.physicalSize = const Size(960, 1800);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      await tester.pumpAndSettle();
      expect(find.text('Klar til å formidle?'), findsOneWidget);
      await navigate(tester, 'Moduler');
      expect(find.text('Hvordan fungerer det?'), findsOneWidget);
      await navigate(tester, 'Min fremdrift');
      await tester.scrollUntilVisible(
        find.text('0 av 4 aktiviteter fullført'),
        145,
      );
      expect(find.text('0 av 4 aktiviteter fullført'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
