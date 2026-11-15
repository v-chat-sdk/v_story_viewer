import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fakes the audio transport only, so the viewer's music preparation and
/// elapsed-time synchronization run through their real implementations.
class StoryNativeAudioProbe {
  final seeks = <Duration>[];
  final calls = <String>[];
  static const _codec = StandardMethodCodec();

  Future<void> install() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global/events'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        calls.add(call.method);
        final arguments = call.arguments as Map<dynamic, dynamic>;
        final id = arguments['playerId'] as String;
        switch (call.method) {
          case 'create':
            messenger.setMockMethodCallHandler(
              MethodChannel('xyz.luan/audioplayers/events/$id'),
              (_) async => null,
            );
            return null;
          case 'setSourceUrl':
          case 'setSourceBytes':
            _emit(id, {'event': 'audio.onPrepared', 'value': true});
            return null;
          case 'seek':
            seeks.add(Duration(milliseconds: arguments['position'] as int));
            _emit(id, {'event': 'audio.onSeekComplete'});
            return null;
          case 'getDuration':
            return 30000;
          case 'getCurrentPosition':
            return 0;
          default:
            return null;
        }
      },
    );
    // Initialize the singleton before entering a widget test's fake-async zone.
    // A pending singleton future must not be carried into a later test zone.
    await AudioPlayer.global.ensureInitialized();
  }

  void _emit(String id, Map<String, Object> event) {
    ServicesBinding.instance.channelBuffers.push(
      'xyz.luan/audioplayers/events/$id',
      _codec.encodeSuccessEnvelope(event),
      (_) {},
    );
  }
}
