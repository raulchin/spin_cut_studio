import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class EditorWorkspaceRoute extends MaterialPageRoute<void> {
  EditorWorkspaceRoute({required super.builder});
}

/// Mantiene la preferencia de orientación de la página, incluso con diálogos encima.
class EditorOrientation extends NavigatorObserver {
  static const _landscape = [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  bool _desired = false;
  bool _requested = false;
  bool _updating = false;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute is PageRoute) _set(topRoute is EditorWorkspaceRoute);
  }

  void restore() => _set(false);

  void _set(bool landscape) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    _desired = landscape;
    if (!_updating && _desired != _requested) unawaited(_update());
  }

  Future<void> _update() async {
    _updating = true;
    while (_desired != _requested) {
      _requested = _desired;
      try {
        await SystemChrome.setPreferredOrientations(
          _requested ? _landscape : [],
        );
      } on PlatformException catch (error) {
        debugPrint('El sistema no aplicó la orientación del editor: $error');
      } on MissingPluginException {
        // La composición responde al tamaño real si no hay soporte nativo.
      }
    }
    _updating = false;
  }
}
