import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

/// On the web: send the session cookie on cross-origin requests (FD1, dev
/// only). Only used when the API base URL is not empty.
HttpClientAdapter? createCredentialsAdapter() =>
    BrowserHttpClientAdapter(withCredentials: true);
