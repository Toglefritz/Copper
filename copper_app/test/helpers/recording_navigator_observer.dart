import 'package:flutter/widgets.dart';

/// A [NavigatorObserver] that records navigation events for assertions.
class RecordingNavigatorObserver extends NavigatorObserver {
  /// Routes that were pushed, in order.
  final List<Route<dynamic>> pushed = <Route<dynamic>>[];

  /// Routes that were popped, in order.
  final List<Route<dynamic>> popped = <Route<dynamic>>[];

  /// Routes that were replaced (the new route), in order.
  final List<Route<dynamic>> replaced = <Route<dynamic>>[];

  /// The names of pushed routes (`null` for unnamed routes).
  List<String?> get pushedNames => pushed.map((Route<dynamic> r) => r.settings.name).toList();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushed.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => popped.add(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) {
      replaced.add(newRoute);
    }
  }
}
