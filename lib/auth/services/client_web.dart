import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

/// Client untuk web: browser yang menyimpan dan mengirim cookie sesi.
http.Client createClient() => BrowserClient()..withCredentials = true;
