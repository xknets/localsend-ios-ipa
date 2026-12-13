import 'dart:async';

import 'package:flutter/services.dart';

const _methodChannel = MethodChannel('ios-delegate-channel');

Future<bool> isReduceMotionEnabledIOS() async {
  return await _methodChannel.invokeMethod('isReduceMotionEnabled') ?? false;
}

Future<bool> getBackgroundTransferEnabledIOS() async {
  return await _methodChannel.invokeMethod<bool>('getBackgroundTransferEnabled') ?? false;
}

Future<void> setBackgroundTransferEnabledIOS(bool enabled) async {
  await _methodChannel.invokeMethod<void>('setBackgroundTransferEnabled', enabled);
}

Future<void> setTransferActiveIOS(bool active) async {
  await _methodChannel.invokeMethod<void>('setTransferActive', active);
}
