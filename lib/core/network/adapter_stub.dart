import 'package:dio/dio.dart';

/// Not on the web (for example `flutter test` on the Dart VM): no special
/// adapter, dio uses its default one.
HttpClientAdapter? createCredentialsAdapter() => null;
