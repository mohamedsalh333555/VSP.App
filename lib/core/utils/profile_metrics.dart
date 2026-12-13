import 'dart:developer' as developer;
import 'dart:ui' show FrameTiming;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Local, profile-only summaries. No account IDs, URLs or response payloads.
class ProfileMetrics {
  static const enabled = kProfileMode &&
      bool.fromEnvironment('VSP_PROFILE_METRICS', defaultValue: true);
  static final _frames = FrameWindow();
  static final _startup = Stopwatch();

  static void start() {
    if (!enabled || _startup.isRunning) return;
    _startup.start();
    SchedulerBinding.instance.addTimingsCallback(_record);
  }

  static void _record(List<FrameTiming> timings) {
    for (final timing in timings) {
      if (_startup.isRunning) {
        _startup.stop();
        developer.log('first_timing_callback_ms=${_startup.elapsedMilliseconds}', name: 'VSP');
      }
      final report = _frames.add(
        timing.buildDuration.inMicroseconds,
        timing.rasterDuration.inMicroseconds,
      );
      if (report != null) developer.log(report, name: 'VSP');
    }
  }

  static Future<T> measure<T>(String operation, Future<T> Function() read) async {
    if (!enabled) return read();
    final watch = Stopwatch()..start();
    var success = false;
    try {
      final value = await read();
      success = true;
      return value;
    } finally {
      developer.log('$operation elapsed_ms=${watch.elapsedMilliseconds} ok=$success', name: 'VSP');
    }
  }
}

class FrameWindow {
  static const count = 120;
  final _build = <int>[];
  final _raster = <int>[];
  int _over = 0;

  String? add(int buildUs, int rasterUs) {
    _build.add(buildUs);
    _raster.add(rasterUs);
    // Fixed 60 Hz reference, independent of device refresh rate.
    if (buildUs * 60 > 1000000 || rasterUs * 60 > 1000000) _over++;
    if (_build.length < count) return null;
    _build.sort();
    _raster.sort();
    const index = (count * 95 + 99) ~/ 100 - 1;
    final report = 'frames=$count build_p95_us=${_build[index]} '
        'raster_p95_us=${_raster[index]} over_60hz_budget=$_over';
    _build.clear();
    _raster.clear();
    _over = 0;
    return report;
  }
}
