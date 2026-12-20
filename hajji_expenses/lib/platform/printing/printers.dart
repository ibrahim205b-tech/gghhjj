import 'dart:io';
import 'dart:typed_data';

import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';

import '../../core/errors.dart';
import '../pdf_documents.dart';
import 'escpos.dart';

/// Printer kinds the app can drive. New kinds are added by implementing
/// [PrinterDriver]; the rest of the app only produces PDFs.
enum PrinterKind {
  system('خدمة الطباعة في أندرويد (A4 / Wi-Fi / USB)'),
  bluetooth('طابعة حرارية بلوتوث (ESC/POS)'),
  network('طابعة حرارية شبكية (Wi-Fi / LAN)');

  final String label;
  const PrinterKind(this.label);
}

class PrinterConfig {
  final PrinterKind kind;
  final PaperSize paper;
  final String? address; // Bluetooth MAC or IP
  final String? name;
  final int port;
  final EscPosMode mode;
  final bool cut;
  const PrinterConfig({
    this.kind = PrinterKind.system,
    this.paper = PaperSize.roll80,
    this.address,
    this.name,
    this.port = 9100,
    this.mode = EscPosMode.raster,
    this.cut = true,
  });

  Map<String, String> toMap() => {
    'kind': kind.name,
    'paper': paper.name,
    'address': ?address,
    'name': ?name,
    'port': '$port',
    'mode': mode.name,
    'cut': cut ? '1' : '0',
  };

  factory PrinterConfig.fromMap(Map<String, String> m) => PrinterConfig(
    kind: PrinterKind.values.firstWhere((k) => k.name == m['kind'], orElse: () => PrinterKind.system),
    paper: PaperSize.values.firstWhere((p) => p.name == m['paper'], orElse: () => PaperSize.roll80),
    address: m['address'],
    name: m['name'],
    port: int.tryParse(m['port'] ?? '') ?? 9100,
    mode: EscPosMode.values.firstWhere((x) => x.name == m['mode'], orElse: () => EscPosMode.raster),
    cut: m['cut'] != '0',
  );

  String get description => switch (kind) {
    PrinterKind.system => 'خدمة أندرويد — ${paper.label}',
    PrinterKind.bluetooth => '${name ?? address ?? 'بلوتوث'} — ${paper.label}',
    PrinterKind.network => '$address:$port — ${paper.label}',
  };
}

abstract class PrinterDriver {
  Future<void> printPdf(Uint8List pdf, PrinterConfig c, {String name = 'document'});
}

class SystemPrintDriver implements PrinterDriver {
  @override
  Future<void> printPdf(Uint8List pdf, PrinterConfig c, {String name = 'document'}) async {
    final ok = await Printing.layoutPdf(name: name, format: c.paper.format, onLayout: (_) async => pdf);
    if (!ok) throw const AppException('PRINT_CANCELLED', 'تم إلغاء الطباعة أو لم تكتمل.');
  }
}

/// Rasterises the PDF (so Arabic is always correct, even on printers with no
/// Arabic code page) and converts it to ESC/POS commands.
Future<List<int>> pdfToEscPos(Uint8List pdf, PrinterConfig c) async {
  final dots = c.paper == PaperSize.roll58 ? 384 : 576;
  final dpi = dots / (c.paper.format.width / 72.0);
  final out = <int>[...EscPos.init];
  await for (final page in Printing.raster(pdf, dpi: dpi)) {
    final img = await page.toImage();
    final bytes = (await img.toByteData())!.buffer.asUint8List();
    out.addAll(EscPos.image(bytes, page.width, page.height, c.mode));
  }
  out.addAll(EscPos.feed(4));
  if (c.cut) out.addAll(EscPos.cut);
  return out;
}

class BluetoothPrintDriver implements PrinterDriver {
  static Future<void> ensurePermissions() async {
    if (!Platform.isAndroid) return;
    final res = await [Permission.bluetoothConnect, Permission.bluetoothScan].request();
    if (res.values.any((s) => s.isPermanentlyDenied)) {
      throw const AppException(
        'BT_PERMISSION',
        'صلاحية البلوتوث مرفوضة. فعّلها من إعدادات الهاتف ← التطبيقات ← صرفيات الحجي.',
      );
    }
  }

  static Future<List<BluetoothInfo>> pairedDevices() async {
    await ensurePermissions();
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const AppException('BT_OFF', 'البلوتوث مطفأ. شغّله ثم حاول مرة أخرى.');
    }
    return PrintBluetoothThermal.pairedBluetooths;
  }

  @override
  Future<void> printPdf(Uint8List pdf, PrinterConfig c, {String name = 'document'}) async {
    if (c.address == null) {
      throw const AppException('NO_PRINTER', 'لم يتم اختيار طابعة بلوتوث. اخترها من الإعدادات ← الطابعة.');
    }
    await ensurePermissions();
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const AppException('BT_OFF', 'البلوتوث مطفأ. شغّله ثم حاول مرة أخرى.');
    }
    final bytes = await pdfToEscPos(pdf, c);
    if (!await PrintBluetoothThermal.connectionStatus) {
      final ok = await PrintBluetoothThermal.connect(macPrinterAddress: c.address!);
      if (!ok) {
        throw const AppException('BT_CONNECT', 'تعذر الاتصال بالطابعة. تأكد أنها مشغلة وقريبة ومقترنة بالهاتف.');
      }
    }
    final sent = await PrintBluetoothThermal.writeBytes(bytes);
    if (!sent) throw const AppException('BT_WRITE', 'فشل إرسال البيانات إلى الطابعة. أعد المحاولة.');
  }
}

class NetworkPrintDriver implements PrinterDriver {
  @override
  Future<void> printPdf(Uint8List pdf, PrinterConfig c, {String name = 'document'}) async {
    if (c.address == null || c.address!.isEmpty) throw const AppException('NO_PRINTER', 'أدخل عنوان IP للطابعة.');
    final bytes = await pdfToEscPos(pdf, c);
    try {
      final s = await Socket.connect(c.address, c.port, timeout: const Duration(seconds: 6));
      try {
        s.add(bytes);
        await s.flush();
      } finally {
        await s.close();
      }
    } on SocketException {
      throw AppException('NET_PRINTER', 'تعذر الوصول إلى الطابعة ${c.address}:${c.port}. تأكد أنها على نفس الشبكة.');
    }
  }
}

PrinterDriver driverFor(PrinterKind k) => switch (k) {
  PrinterKind.system => SystemPrintDriver(),
  PrinterKind.bluetooth => BluetoothPrintDriver(),
  PrinterKind.network => NetworkPrintDriver(),
};
