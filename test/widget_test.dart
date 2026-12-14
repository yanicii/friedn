import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friedn/main.dart';
import 'package:friedn/models/blocking_session.dart';
import 'package:friedn/providers/app_state_provider.dart';
import 'package:friedn/services/native_service.dart';
import 'package:friedn/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.friedn.friedn/native');
  const app = 'example.reader';
  const tag = '010203';
  late List<MethodCall> calls;
  late bool blocking;
  late int? endTime;
  int? stoppedAt;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
    calls = [];
    blocking = false;
    endTime = null;
    stoppedAt = null;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      switch (call.method) {
        case 'getInstalledApps':
          return [
            {'packageName': 'example.video', 'appName': 'Video'},
            {'packageName': app, 'appName': 'Reader'},
          ];
        case 'isNfcAvailable':
        case 'isNfcEnabled':
        case 'isAccessibilityServiceEnabled':
        case 'isOverlayPermissionGranted':
          return true;
        case 'getBlockingState':
          return {
            'enabled': blocking,
            'endTime': endTime,
            'stoppedAt': stoppedAt,
          };
        case 'setBlockingEnabled':
          if (blocking && call.arguments['enabled'] == false) {
            final now = DateTime.now().millisecondsSinceEpoch;
            stoppedAt = endTime != null && endTime! < now ? endTime : now;
          }
          blocking = call.arguments['enabled'] as bool;
          endTime = call.arguments['endTime'] as int?;
      }
      return null;
    });
  });

  tearDown(() {
    NativeService.setNfcTagScannedCallback(null);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test(
    'app selection is sorted, sent to Android and restored from storage',
    () async {
      final provider = AppStateProvider();
      addTearDown(provider.dispose);
      await provider.init();
      expect(provider.installedApps.map((item) => item.appName), [
        'Reader',
        'Video',
      ]);

      await provider.toggleAppBlocked(app);
      expect(StorageService.getBlockedApps(), [app]);
      expect(calls.last.method, 'setBlockedApps');
      expect(calls.last.arguments['apps'], [app]);

      final reloaded = AppStateProvider();
      addTearDown(reloaded.dispose);
      await reloaded.init();
      expect(reloaded.installedApps.first.isBlocked, isTrue);
      await reloaded.selectAllApps();
      expect(StorageService.getBlockedApps(), [app, 'example.video']);
      await reloaded.clearAllApps();
      expect(calls.last.arguments['apps'], isEmpty);
      expect(StorageService.getBlockedApps(), isEmpty);
      expect(reloaded.installedApps.every((item) => !item.isBlocked), isTrue);
    },
  );

  test('tag registration completes setup and removal resets it', () async {
    final provider = AppStateProvider();
    addTearDown(provider.dispose);
    await provider.init();
    await provider.toggleAppBlocked(app);
    expect(provider.isSetupComplete, isFalse);

    await provider.registerNfcTag(tag);
    expect(provider.isSetupComplete, isTrue);
    expect(StorageService.getRegisteredTagId(), tag);
    expect(calls.last.method, 'setRegisteredNfcTagId');
    expect(calls.last.arguments['tagId'], tag);

    await provider.clearRegisteredTag();
    expect(provider.isSetupComplete, isFalse);
    expect(StorageService.getRegisteredTagId(), isNull);
    expect(calls.last.arguments['tagId'], isNull);
  });

  test('manual blocking records a completed session', () async {
    final provider = AppStateProvider();
    addTearDown(provider.dispose);
    await provider.init();
    await provider.toggleAppBlocked(app);
    await provider.setBlockingEnabled(true);
    expect(blocking, isTrue);
    expect(StorageService.getCurrentSessionStart(), isNotNull);
    await provider.setBlockingEnabled(false);
    expect(blocking, isFalse);
    expect(StorageService.getCurrentSessionStart(), isNull);
    expect(StorageService.getBlockingSessions().single.blockedApps, [app]);
    expect(provider.blockingSessions.single.endTime, isNotNull);
  });

  testWidgets('expired focus timer stops blocking and clears its deadline', (
    tester,
  ) async {
    final provider = AppStateProvider();
    try {
      await provider.init();
      await provider.setBlockingWithTimer(Duration.zero);
      expect(blocking, isTrue);
      expect(endTime, isNotNull);
      await tester.pump(const Duration(seconds: 1));
      expect(blocking, isFalse);
      expect(endTime, isNull);
      expect(StorageService.getBlockingEndTime(), isNull);
      expect(provider.blockingSessions, hasLength(1));
    } finally {
      provider.dispose();
    }
  });

  test(
    'statistics count completed focus time and tolerate invalid storage',
    () async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
      final start = yesterday.millisecondsSinceEpoch;
      await StorageService.setBlockingSessions([
        BlockingSession(
          startTime: start,
          endTime: start + 180000,
          blockedApps: [app],
        ),
      ]);
      final provider = AppStateProvider();
      addTearDown(provider.dispose);
      await provider.init();
      final stats = provider.getBlockingStats();
      expect(stats.totalMinutes, 3);
      expect(stats.todayMinutes, 0);
      expect(stats.topBlockedApps.single.appName, 'Reader');
      expect(stats.topBlockedApps.single.totalMinutes, 3);
      expect(BlockingSession.decodeList('{broken'), isEmpty);
    },
  );

  for (final scannedTag in ['other-tag', tag]) {
    testWidgets(
      'an NFC scan only unlocks for the registered tag ($scannedTag)',
      (tester) async {
        await StorageService.setRegisteredTagId(tag);
        blocking = true;
        NativeService.init();
        await tester.pumpWidget(const FriendApp());
        await tester.pumpAndSettle();
        const codec = StandardMethodCodec();
        await binding.defaultBinaryMessenger.handlePlatformMessage(
          channel.name,
          codec.encodeMethodCall(
            MethodCall('onNfcTagScanned', {'tagId': scannedTag}),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
        expect(blocking, scannedTag != tag);
      },
    );
  }

  testWidgets('accessibility settings only open after affirmative consent', (
    tester,
  ) async {
    await tester.pumpWidget(const FriendApp());
    await tester.pumpAndSettle();
    final settings = find.text('Accessibility Service');
    await tester.ensureVisible(settings);
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.text('Allow accessibility access?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      calls.any((call) => call.method == 'openAccessibilitySettings'),
      isFalse,
    );

    await tester.tap(settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree and open settings'));
    await tester.pumpAndSettle();
    expect(
      calls.where((call) => call.method == 'openAccessibilitySettings'),
      hasLength(1),
    );
  });
  test('cold start reconciles expired native deadline', () async {
    endTime = DateTime.now().millisecondsSinceEpoch - 10000;
    blocking = true;
    final provider = AppStateProvider();
    addTearDown(provider.dispose);
    await provider.init();
    expect(provider.isBlockingEnabled, false);
  });

  test('native stop ends focus time accounting', () async {
    await StorageService.setCurrentSessionStart(
      DateTime.now()
          .subtract(const Duration(minutes: 45))
          .millisecondsSinceEpoch,
    );
    blocking = true;
    final provider = AppStateProvider();
    addTearDown(provider.dispose);
    await provider.init();
    blocking = false;
    stoppedAt = StorageService.getCurrentSessionStart()! + 600000;
    await Future.wait([
      provider.refreshPermissionStates(),
      provider.refreshPermissionStates(),
    ]);
    expect(provider.blockingSessions.single.endTime, stoppedAt);
    expect(provider.getBlockingStats().totalMinutes, 10);
    expect(StorageService.getCurrentSessionStart(), isNull);
  });

  testWidgets('system back cancels pending activation', (tester) async {
    await StorageService.setRegisteredTagId(tag);
    await StorageService.setBlockedApps([app]);
    NativeService.init();
    await tester.pumpWidget(const FriendApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Enable Blocking'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Enable Blocking'), findsNothing);
    await tester.tap(find.byTooltip('Privacy policy'));
    await tester.pumpAndSettle();
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onNfcTagScanned', {'tagId': tag}),
      ),
      (_) {},
    );
    await tester.pump();
    expect(blocking, false);
    expect(find.text('Close'), findsOneWidget);
  });
  test('late addition does not inherit earlier focus minutes', () async {
    await StorageService.setCurrentSessionStart(
      DateTime.now()
          .subtract(const Duration(minutes: 45))
          .millisecondsSinceEpoch,
    );
    await StorageService.setBlockedApps([app]);
    blocking = true;
    final provider = AppStateProvider();
    addTearDown(provider.dispose);
    await provider.init();
    await provider.toggleAppBlocked('example.video');
    final reloaded = AppStateProvider();
    addTearDown(reloaded.dispose);
    await reloaded.init();
    await reloaded.setBlockingEnabled(false);
    expect(reloaded.getBlockingStats().totalMinutes, 45);
    expect(
      reloaded
          .getBlockingStats()
          .topBlockedApps
          .where((e) => e.packageName == 'example.video')
          .single
          .totalMinutes,
      0,
    );
  });
  testWidgets('ready dashboard activates on idle tag scan as documented', (
    tester,
  ) async {
    await StorageService.setRegisteredTagId(tag);
    await StorageService.setBlockedApps([app]);
    NativeService.init();
    await tester.pumpWidget(const FriendApp());
    await tester.pumpAndSettle();
    expect(find.text('Ready to Block'), findsOneWidget);
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onNfcTagScanned', {'tagId': tag}),
      ),
      (_) {},
    );
    await tester.pump();
    expect(blocking, true);
  });
  testWidgets('a confirmed timer scan uses the chosen duration', (
    tester,
  ) async {
    await StorageService.setRegisteredTagId(tag);
    await StorageService.setBlockedApps([app]);
    NativeService.init();
    await tester.pumpWidget(const FriendApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Set Timer'));
    await tester.tap(find.text('Set Timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Enable Timer Blocking'), findsOneWidget);
    final before = DateTime.now().millisecondsSinceEpoch;
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onNfcTagScanned', {'tagId': tag}),
      ),
      (_) {},
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(blocking, isTrue);
    expect(
      endTime,
      inInclusiveRange(
        before + 3600000,
        DateTime.now().millisecondsSinceEpoch + 3600000,
      ),
    );
    expect(find.text('Enable Timer Blocking'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('active sessions keep their original NFC tag', () async {
    await StorageService.setRegisteredTagId(tag);
    blocking = true;
    final provider = AppStateProvider();
    addTearDown(provider.dispose);
    await provider.init();
    await provider.clearRegisteredTag();
    await provider.registerNfcTag('replacement');
    expect(provider.registeredTagId, tag);
    expect(StorageService.getRegisteredTagId(), tag);
    expect(
      calls.where((call) => call.method == 'setRegisteredNfcTagId'),
      isEmpty,
    );
  });
}
