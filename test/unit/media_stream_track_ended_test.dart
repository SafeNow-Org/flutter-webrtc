import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_webrtc/src/native/media_stream_track_impl.dart';

/// A local track whose capture the platform ended on its own (Android stops
/// a screen capture when the user taps "Stop sharing", or when the app's
/// mediaProjection service goes away) reports it through `onEnded`, so the
/// app stops sending a track that carries no picture any more.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const eventChannel = MethodChannel('FlutterWebRTC.Event');

  setUp(() {
    messenger.setMockMethodCallHandler(eventChannel, (call) async => null);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(eventChannel, null);
  });

  Future<void> platformSends(Map<String, dynamic> event) async {
    await messenger.handlePlatformMessage(
      'FlutterWebRTC.Event',
      const StandardMethodCodec().encodeSuccessEnvelope(event),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);
  }

  test('the platform ending a local track calls its onEnded', () async {
    final track =
        MediaStreamTrackNative('screen-1', 'video', 'video', true, 'local');
    final other =
        MediaStreamTrackNative('camera-1', 'video', 'video', true, 'local');
    var ended = 0;
    var otherEnded = 0;
    track.onEnded = () => ended++;
    other.onEnded = () => otherEnded++;

    await platformSends(
        {'event': 'mediaStreamTrackEnded', 'trackId': 'screen-1'});

    expect(ended, 1);
    expect(otherEnded, 0, reason: 'only the track that ended');

    await platformSends(
        {'event': 'mediaStreamTrackEnded', 'trackId': 'screen-1'});
    expect(ended, 1, reason: 'a track ends once');
  });
}
