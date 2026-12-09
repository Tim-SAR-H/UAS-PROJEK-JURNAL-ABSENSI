// Unit test Platform Channel (Materi P10).
// Channel dipalsukan dengan mock handler, jadi Kotlin tidak perlu berjalan.
import 'package:absensi/services/native_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(NativeService.channelName);
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'showToast':
          return true;
        case 'vibrate':
          return true;
        case 'getBatteryLevel':
          return 76;
      }
      throw MissingPluginException();
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('nama channel sama dengan MainActivity.kt', () {
    expect(NativeService.channelName, 'com.teamsarh.jurnalabsensi/native');
  });

  test('showToast mengirim pesan dan durasi ke Kotlin', () async {
    final native = NativeService(isAndroid: true);

    final shown = await native.showToast('Absensi tercatat', isLong: true);

    expect(shown, isTrue);
    expect(calls.single.method, 'showToast');
    expect(calls.single.arguments, {'message': 'Absensi tercatat', 'isLong': true});
  });

  test('getBatteryLevel dan vibrate mengembalikan hasil dari native', () async {
    final native = NativeService(isAndroid: true);

    expect(await native.getBatteryLevel(), 76);
    expect(await native.vibrate(durationMs: 50), isTrue);
    expect(calls.last.arguments, {'durationMs': 50});
  });

  test('PlatformException dari Kotlin ditangani tanpa crash', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'UNAVAILABLE', message: 'Baterai tidak tersedia');
    });
    final native = NativeService(isAndroid: true);

    expect(await native.getBatteryLevel(), isNull);
    expect(await native.showToast('halo'), isFalse);
  });

  test('di luar Android channel tidak dipanggil sama sekali', () async {
    final native = NativeService(isAndroid: false);

    expect(await native.showToast('halo'), isFalse);
    expect(await native.getBatteryLevel(), isNull);
    expect(calls, isEmpty);
  });
}
