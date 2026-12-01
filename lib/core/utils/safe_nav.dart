import 'package:flutter/material.dart';

class SafeNav {
  static final Set<String> _activeRoutes = {};
  static final Set<String> _activeSheets = {};
  static final Set<String> _activeDialogs = {};

  /// Prevent duplicate route pushes. Lock is released when the route returns.
  static Future<T?> push<T>(BuildContext context, Route<T> route, {String? key}) async {
    final routeKey = key ?? route.settings.name ?? route.runtimeType.toString();

    if (_activeRoutes.contains(routeKey)) {
      debugPrint("🚫 Blocked Navigator.push: Route '$routeKey' is already open/transitioning.");
      return null;
    }

    _activeRoutes.add(routeKey);
    debugPrint("🚀 SafeNav: Pushing Route '$routeKey'");

    try {
      final result = await Navigator.push(context, route);
      return result;
    } finally {
      _activeRoutes.remove(routeKey);
      debugPrint("🗑️ SafeNav: Route '$routeKey' returned / popped.");
    }
  }

  /// Prevent duplicate bottom sheets. Lock is released when the sheet is dismissed.
  static Future<T?> showSheet<T>(
    BuildContext context,
    WidgetBuilder builder, {
    required String key,
    bool isScrollControlled = true,
    Color backgroundColor = Colors.transparent,
  }) async {
    if (_activeSheets.contains(key)) {
      debugPrint("🚫 Blocked showModalBottomSheet: Bottom sheet '$key' is already open.");
      return null;
    }

    _activeSheets.add(key);
    debugPrint("🚀 SafeNav: Opening Bottom Sheet '$key'");

    try {
      final result = await showModalBottomSheet<T>(
        context: context,
        isScrollControlled: isScrollControlled,
        backgroundColor: backgroundColor,
        builder: builder,
      );
      return result;
    } finally {
      _activeSheets.remove(key);
      debugPrint("🗑️ SafeNav: Bottom Sheet '$key' dismissed.");
    }
  }

  /// Prevent duplicate standard dialogs. Lock is released when the dialog is dismissed.
  static Future<T?> showDlg<T>(
    BuildContext context,
    WidgetBuilder builder, {
    required String key,
    bool barrierDismissible = true,
  }) async {
    if (_activeDialogs.contains(key)) {
      debugPrint("🚫 Blocked showDialog: Dialog '$key' is already open.");
      return null;
    }

    _activeDialogs.add(key);
    debugPrint("🚀 SafeNav: Opening Dialog '$key'");

    try {
      final result = await showDialog<T>(
        context: context,
        barrierDismissible: barrierDismissible,
        builder: builder,
      );
      return result;
    } finally {
      _activeDialogs.remove(key);
      debugPrint("🗑️ SafeNav: Dialog '$key' dismissed.");
    }
  }

  /// Prevent duplicate general dialogs. Lock is released when the dialog is dismissed.
  static Future<T?> showGenDlg<T>(
    BuildContext context, {
    required String key,
    required RoutePageBuilder pageBuilder,
    bool barrierDismissible = true,
    String? barrierLabel,
    Duration transitionDuration = const Duration(milliseconds: 350),
    RouteTransitionsBuilder? transitionBuilder,
  }) async {
    if (_activeDialogs.contains(key)) {
      debugPrint("🚫 Blocked showGeneralDialog: Dialog '$key' is already open.");
      return null;
    }

    _activeDialogs.add(key);
    debugPrint("🚀 SafeNav: Opening General Dialog '$key'");

    try {
      final result = await showGeneralDialog<T>(
        context: context,
        barrierDismissible: barrierDismissible,
        barrierLabel: barrierLabel,
        transitionDuration: transitionDuration,
        pageBuilder: pageBuilder,
        transitionBuilder: transitionBuilder,
      );
      return result;
    } finally {
      _activeDialogs.remove(key);
      debugPrint("🗑️ SafeNav: General Dialog '$key' dismissed.");
    }
  }
}
