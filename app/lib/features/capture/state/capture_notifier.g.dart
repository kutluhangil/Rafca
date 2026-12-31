// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CaptureController)
final captureControllerProvider = CaptureControllerProvider._();

final class CaptureControllerProvider
    extends $NotifierProvider<CaptureController, CaptureState> {
  CaptureControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captureControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureControllerHash();

  @$internal
  @override
  CaptureController create() => CaptureController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CaptureState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CaptureState>(value),
    );
  }
}

String _$captureControllerHash() => r'6166340de99ba39482b4d9a40fd673de88668aea';

abstract class _$CaptureController extends $Notifier<CaptureState> {
  CaptureState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CaptureState, CaptureState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CaptureState, CaptureState>,
              CaptureState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
