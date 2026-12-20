import 'package:flutter/foundation.dart';

abstract final class DataEvents {
  static final ValueNotifier<int> catalog = ValueNotifier<int>(0);
  static final ValueNotifier<int> settings = ValueNotifier<int>(0);
  static final ValueNotifier<int> sales = ValueNotifier<int>(0);
  static final ValueNotifier<int> notifications = ValueNotifier<int>(0);

  static void catalogChanged() => catalog.value++;
  static void settingChanged() => settings.value++;
  static void salesChanged() => sales.value++;
  static void notificationsChanged() => notifications.value++;
}
