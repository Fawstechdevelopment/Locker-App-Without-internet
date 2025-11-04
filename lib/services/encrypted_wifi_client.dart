import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:http/http.dart' as http;

/// AES-ECB encrypted client for communicating with ESP32 over Wi‑Fi.
class EncryptedWifiClient {
  static const _esp32Ip = "192.168.4.1"; // ESP32 IP
  static const _port = 80;
  static const _endpoint = "/locker";

  static final _aesKeyBytes = [
    0x60, 0x3d, 0xeb, 0x10,
    0x15, 0xca, 0x71, 0xbe,
    0x2b, 0x73, 0xae, 0xf0,
    0x85, 0x7d, 0x77, 0x81,
  ];

  static String get _baseUrl => "http://$_esp32Ip:$_port$_endpoint";

  static final _key = encrypt.Key(Uint8List.fromList(_aesKeyBytes));
  static final _encrypter = encrypt.Encrypter(
    encrypt.AES(_key, mode: encrypt.AESMode.ecb, padding: "PKCS7"),
  );

  /// Encrypt JSON string into AES-ECB Base64
  static String encryptBase64(String plainText) {
    final encrypted = _encrypter.encrypt(plainText);
    return base64Encode(encrypted.bytes);
  }

  /// Decrypt AES-ECB Base64 string
  static String decryptBase64(String encryptedB64) {
    final encryptedBytes = base64Decode(encryptedB64);
    final decrypted = _encrypter.decrypt(encrypt.Encrypted(encryptedBytes));
    return decrypted;
  }

  /// Sends encrypted POST request and returns decrypted response
  static Future<Map<String, dynamic>> sendEncryptedRequest(
    Map<String, dynamic> payload,
  ) async {
    final jsonData = jsonEncode(payload);
    final encryptedData = encryptBase64(jsonData);

    // Debug logs to help diagnose failures on-device
    // These prints will appear in logcat and flutter run console
    // Remove or reduce once confirmed working
    // Note: printing the encrypted payload can be noisy; we log length only

    http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {"Content-Type": "text/plain"},
            body: encryptedData,
          )
          .timeout(const Duration(seconds: 5));
    } on TimeoutException catch (e) {
      throw Exception('Request timed out to $_baseUrl: $e');
    } catch (e) {
      throw Exception('Network error posting to $_baseUrl: $e');
    }


    if (response.statusCode != 200) {
      throw Exception("HTTP ${response.statusCode}: ${response.reasonPhrase}");
    }

    final decryptedResponse = decryptBase64(response.body.trim());

    try {
      return jsonDecode(decryptedResponse) as Map<String, dynamic>;
    } catch (_) {
      return {"raw": decryptedResponse};
    }
  }

  /// Quick reachability probe for diagnostics
  static Future<String> diagnoseReachability() async {
    try {
      final res = await http.get(Uri.parse(_baseUrl)).timeout(const Duration(seconds: 3));
      return 'GET $_baseUrl => ${res.statusCode} body:${res.body.length > 120 ? '${res.body.substring(0, 120)}…' : res.body}';
    } on TimeoutException catch (_) {
      return 'GET $_baseUrl timed out';
    } catch (e) {
      return 'GET $_baseUrl failed: $e';
    }
  }
}