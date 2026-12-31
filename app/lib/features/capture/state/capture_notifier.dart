import 'dart:math' as math;

import 'package:permission_handler/permission_handler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:spine_clustering/spine_clustering.dart';

import 'capture_state.dart';

part 'capture_notifier.g.dart';

/// Computes roll (side-to-side skew) and pitch (forward/backward tilt from
/// vertical) in degrees for a phone held parallel to a vertical bookshelf.
///
/// Works in both portrait (`|y| >= |x|`) and landscape (`|x| > |y|`):
/// - Upright portrait facing a vertical shelf `(0, 9.81, 0)` -> `(0°, 0°)`.
/// - Upright landscape facing a vertical shelf `(±9.81, 0, 0)` -> `(0°, 0°)`.
/// - Lying flat on a table `(0, 0, ±9.81)` -> `pitch = ±90°` (not leveled).
({double rollDegrees, double pitchDegrees}) computeShelfTiltDegrees(
  double x,
  double y,
  double z,
) {
  final inPlaneMag = math.sqrt(x * x + y * y);
  final pitch = math.atan2(z, inPlaneMag) * 180.0 / math.pi;

  final double roll;
  if (y.abs() >= x.abs()) {
    // Portrait upright (or inverted): gravity mostly along Y; skew is along X.
    roll = math.atan2(x, y.abs()) * 180.0 / math.pi;
  } else {
    // Landscape upright: gravity mostly along X; skew is along Y.
    roll = math.atan2(y, x.abs()) * 180.0 / math.pi;
  }

  return (rollDegrees: roll, pitchDegrees: pitch);
}

@riverpod
class CaptureController extends _$CaptureController {
  @override
  CaptureState build() => const CaptureIdle();

  /// Checks camera permission status.
  Future<bool> checkPermission() async {
    final status = await Permission.camera.status;
    if (status.isGranted) {
      if (state is! CaptureCapturing) {
        state = const CaptureCapturing();
      }
      return true;
    } else {
      state = const CapturePermissionRequired();
      return false;
    }
  }

  /// Requests camera permission from user, opening OS settings when the
  /// permission has already been permanently denied so the user is never stuck.
  Future<bool> requestPermission() async {
    final current = await Permission.camera.status;
    if (current.isPermanentlyDenied || current.isRestricted) {
      await openAppSettings();
      return false;
    }

    final result = await Permission.camera.request();
    if (result.isGranted) {
      state = const CaptureCapturing();
      return true;
    }
    if (result.isPermanentlyDenied || result.isRestricted) {
      await openAppSettings();
    }
    state = const CapturePermissionRequired();
    return false;
  }

  /// Updates roll & pitch angles in degrees, plus stability boolean.
  ///
  /// SPINE_BLUEPRINT.md 7.1: roll & pitch must be within +/- 7 degrees.
  void updateSensors({
    required double rollDegrees,
    required double pitchDegrees,
    required bool isStable,
  }) {
    if (state is! CaptureCapturing) return;

    final current = state as CaptureCapturing;
    const maxTilt = 7.0;
    final isLeveled = rollDegrees.abs() <= maxTilt && pitchDegrees.abs() <= maxTilt;

    state = current.copyWith(
      isLeveled: isLeveled,
      isStable: isStable,
      roll: rollDegrees,
      pitch: pitchDegrees,
    );
  }

  void toggleFlash() {
    if (state is! CaptureCapturing) return;
    final current = state as CaptureCapturing;
    state = current.copyWith(flashOn: !current.flashOn);
  }

  void setPhotoCaptured(String path) {
    if (state is CaptureCapturing) {
      final current = state as CaptureCapturing;
      state = current.copyWith(lastPhotoPath: path);
    }
  }

  void startCropping(String imagePath) {
    state = CaptureCropping(imagePath: imagePath);
  }

  void startProcessing(String imagePath) {
    state = CaptureProcessing(
      imagePath: imagePath,
      progress: 0.0,
      logLines: const ['TARAMA BAŞLATILDI...'],
    );
  }

  void updateProcessingProgress(
    double progress,
    String log, {
    List<SpineCandidate>? detected,
  }) {
    if (state is! CaptureProcessing) return;
    final current = state as CaptureProcessing;
    final lines = List<String>.from(current.logLines)..add(log);
    if (lines.length > 5) {
      lines.removeRange(0, lines.length - 5);
    }

    state = current.copyWith(
      progress: progress.clamp(0.0, 1.0),
      logLines: lines,
      detectedCandidates: detected ?? current.detectedCandidates,
    );
  }

  void completeProcessing(String imagePath, List<SpineCandidate> candidates) {
    state = CaptureDone(imagePath: imagePath, candidates: candidates);
  }

  void setError(String message, CapturePhase phase) {
    state = CaptureError(message: message, phase: phase);
  }

  void reset() {
    state = const CaptureIdle();
  }
}
