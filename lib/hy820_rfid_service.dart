import 'dart:async';
import 'package:flutter/services.dart';

/// Service to listen for RFID tag events from the native HY820 plugin.
class Hy820RfidService {
  static const EventChannel _rfidEventChannel =
      EventChannel('hy820_rfid/event');
  static const MethodChannel _controlChannel =
      MethodChannel('hy820_rfid/control');

  Stream<String>? _epcStream;
  StreamSubscription? _subscription;

  /// Expose EPC tag stream
  Stream<String> get epcStream {
    _epcStream ??= _rfidEventChannel
        .receiveBroadcastStream()
        .map((event) => event.toString());
    return _epcStream!;
  }

  /// Start listening with callbacks (alternative to manual .listen())
  void startListening({
    required void Function(String epc) onTag,
    required void Function(String error) onError,
  }) {
    _subscription = epcStream.listen(
      (epc) => onTag(epc),
      onError: (e) => onError(e.toString()),
    );
  }

  /// Stop listening
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Start inventory (ask native to start scanning)
  Future<void> startInventory() async {
    await _controlChannel.invokeMethod('startReader');
  }

  /// Stop inventory
  Future<void> stopInventory() async {
    await _controlChannel.invokeMethod('stopReader');
  }

  /// Extra methods (implement native side)
  Future setAntennaPower(int power) async {
    await _controlChannel.invokeMethod('setAntennaPower', {"power": power});
  }

  Future setFrequency(int region) async {
    await _controlChannel.invokeMethod('setFrequency', {"region": region});
  }

  Future readTagEpcMatch(String epc,
      {required String accessPassword}) async {
    await _controlChannel.invokeMethod('readTagEpcMatch', {
      "epc": epc,
      "accessPassword": accessPassword,
    });
  }

  Future writeEpc(String newEpc,
      {String? matchEpc, required String accessPassword}) async {
    await _controlChannel.invokeMethod('writeEpc', {
      "newEpc": newEpc,
      "matchEpc": matchEpc,
      "accessPassword": accessPassword,
    });
  }
}
