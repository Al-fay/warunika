import 'package:flutter/foundation.dart';

abstract final class DataEvents {
  static final ValueNotifier<int> catalog = ValueNotifier<int>(0);

  static void catalogChanged() => catalog.value++;
}
