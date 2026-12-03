// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'selected_organization_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Organisation courante, persistée localement (table Drift `app_settings`)
/// afin de survivre au redémarrage de l'application.
///
/// État global de l'application : `keepAlive` empêche la libération du
/// provider pendant les `await` des écrans qui l'appellent sans l'écouter.

@ProviderFor(SelectedOrganizationController)
final selectedOrganizationControllerProvider =
    SelectedOrganizationControllerProvider._();

/// Organisation courante, persistée localement (table Drift `app_settings`)
/// afin de survivre au redémarrage de l'application.
///
/// État global de l'application : `keepAlive` empêche la libération du
/// provider pendant les `await` des écrans qui l'appellent sans l'écouter.
final class SelectedOrganizationControllerProvider
    extends $AsyncNotifierProvider<SelectedOrganizationController, String?> {
  /// Organisation courante, persistée localement (table Drift `app_settings`)
  /// afin de survivre au redémarrage de l'application.
  ///
  /// État global de l'application : `keepAlive` empêche la libération du
  /// provider pendant les `await` des écrans qui l'appellent sans l'écouter.
  SelectedOrganizationControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedOrganizationControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedOrganizationControllerHash();

  @$internal
  @override
  SelectedOrganizationController create() => SelectedOrganizationController();
}

String _$selectedOrganizationControllerHash() =>
    r'75a2d5fb0fa98376bc834eb7cf265e5a7c6dd016';

/// Organisation courante, persistée localement (table Drift `app_settings`)
/// afin de survivre au redémarrage de l'application.
///
/// État global de l'application : `keepAlive` empêche la libération du
/// provider pendant les `await` des écrans qui l'appellent sans l'écouter.

abstract class _$SelectedOrganizationController
    extends $AsyncNotifier<String?> {
  FutureOr<String?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
