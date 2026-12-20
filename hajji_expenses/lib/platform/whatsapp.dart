import 'dart:convert';
import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/errors.dart';
import '../domain/models.dart';

enum ShareResult { openedWhatsApp, openedBusiness, openedShareSheet }

/// Mode A: manual sharing through Android intents (works today, no account).
class WhatsAppShare {
  static const whatsappPackage = 'com.whatsapp';
  static const businessPackage = 'com.whatsapp.w4b';

  static Uri chatUri(String phone, String text) =>
      Uri.parse('https://wa.me/${phone.isEmpty ? '' : phone}?text=${Uri.encodeComponent(text)}');

  /// Opens WhatsApp (or WhatsApp Business) with the message ready to send.
  /// Falls back to the Android share sheet when WhatsApp is not installed.
  /// Never throws for a missing app: registration must not depend on it.
  static Future<ShareResult> send(String text, {required String phone, bool preferBusiness = false}) async {
    final uri = chatUri(phone, text);
    if (Platform.isAndroid) {
      for (final pkg in preferBusiness ? [businessPackage, whatsappPackage] : [whatsappPackage, businessPackage]) {
        final intent = AndroidIntent(action: 'action_view', data: uri.toString(), package: pkg);
        try {
          if (await intent.canResolveActivity() == true) {
            await intent.launch();
            return pkg == businessPackage ? ShareResult.openedBusiness : ShareResult.openedWhatsApp;
          }
        } catch (_) {
          // try the next option
        }
      }
    } else if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return ShareResult.openedWhatsApp;
    }
    await SharePlus.instance.share(ShareParams(text: text));
    return ShareResult.openedShareSheet;
  }
}

/// Mode B: automatic delivery through the official WhatsApp Business Cloud
/// API. The WhatsApp access token lives ONLY on the restaurant's own server;
/// the app sends the expense to that server, which calls Meta. Until a
/// server URL is configured, this mode is reported as "not configured" and
/// nothing is claimed to be sent.
class CloudNotifier {
  static const _storage = FlutterSecureStorage();
  static const _keyName = 'cloud_backend_key';

  static Future<void> saveDeviceKey(String? key) async {
    if (key == null || key.isEmpty) {
      await _storage.delete(key: _keyName);
    } else {
      await _storage.write(key: _keyName, value: key);
    }
  }

  static Future<bool> hasDeviceKey() async => (await _storage.read(key: _keyName))?.isNotEmpty ?? false;

  /// Returns true only when the server confirms it accepted the message.
  static Future<bool> send(String? backendUrl, Expense e, String text) async {
    if (backendUrl == null || backendUrl.isEmpty) {
      throw const AppException(
        'CLOUD_NOT_CONFIGURED',
        'الإرسال التلقائي غير مُهيأ. يتطلب خادماً وحساب WhatsApp Business API.',
      );
    }
    final key = await _storage.read(key: _keyName);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.postUrl(Uri.parse('$backendUrl/expense-notification'));
      req.headers.contentType = ContentType.json;
      if (key != null) req.headers.set('authorization', 'Bearer $key');
      req.add(
        utf8.encode(
          jsonEncode({
            'receipt_no': e.receiptNo,
            'title': e.title,
            'amount': e.amount,
            'created_at': e.createdAt,
            'notes': e.notes,
            'registered_by': e.createdByName,
            'status': e.status.name,
            'text': text,
          }),
        ),
      );
      final res = await req.close().timeout(const Duration(seconds: 15));
      await res.drain<void>();
      if (res.statusCode != 200 && res.statusCode != 202) {
        throw AppException('CLOUD_FAILED', 'رفض الخادم الإرسال (${res.statusCode}).');
      }
      return true;
    } on SocketException {
      throw const AppException('CLOUD_OFFLINE', 'لا يوجد اتصال بالخادم. تم حفظ الصرفية؛ يمكنك الإرسال يدوياً.');
    } finally {
      client.close();
    }
  }
}
