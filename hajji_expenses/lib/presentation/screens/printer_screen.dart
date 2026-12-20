import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../platform/pdf_documents.dart';
import '../../platform/printing/escpos.dart';
import '../../platform/printing/printers.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PrinterScreen extends ConsumerStatefulWidget {
  const PrinterScreen({super.key});
  @override
  ConsumerState<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends ConsumerState<PrinterScreen> {
  late PrinterConfig _c = ref.read(appProvider).printer;
  late final _ip = TextEditingController(text: _c.kind == PrinterKind.network ? _c.address ?? '' : '');
  late final _port = TextEditingController(text: '${_c.port}');
  List<BluetoothInfo>? _devices;
  bool _scanning = false;
  String? _status;

  Future<void> _scan() async {
    setState(() {
      _scanning = true;
      _status = null;
    });
    try {
      final list = await BluetoothPrintDriver.pairedDevices();
      setState(() {
        _devices = list;
        _status = list.isEmpty
            ? 'لا توجد أجهزة مقترنة. اقرن الطابعة أولاً من إعدادات البلوتوث في الهاتف (الرمز غالباً 0000 أو 1234).'
            : null;
      });
    } catch (e) {
      setState(() => _status = errorText(e));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _save() async {
    var c = _c;
    if (c.kind == PrinterKind.network) {
      c = PrinterConfig(
        kind: c.kind,
        paper: c.paper,
        address: _ip.text.trim(),
        port: int.tryParse(_port.text) ?? 9100,
        mode: c.mode,
        cut: c.cut,
      );
    }
    await ref.read(appProvider.notifier).savePrinter(c);
    setState(() => _c = c);
  }

  Future<void> _test() async {
    await _save();
    if (!mounted) return;
    final st = ref.read(appProvider);
    await guard(context, () async {
      final pdf = await PdfDocuments.testPage(st.settings.restaurantName, _c.paper);
      await driverFor(_c.kind).printPdf(pdf, _c, name: 'test');
    }, success: 'تم إرسال صفحة الاختبار');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إعداد الطابعة')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const SectionTitle('نوع الطابعة'),
          Card(
            child: RadioGroup<PrinterKind>(
              groupValue: _c.kind,
              onChanged: (v) => setState(
                () => _c = PrinterConfig(
                  kind: v!,
                  paper: v == PrinterKind.system ? PaperSize.a4 : _c.paper,
                  address: v == _c.kind ? _c.address : null,
                  name: v == _c.kind ? _c.name : null,
                  mode: _c.mode,
                  cut: _c.cut,
                ),
              ),
              child: Column(
                children: [
                  for (final k in PrinterKind.values) RadioListTile<PrinterKind>(value: k, title: Text(k.label)),
                ],
              ),
            ),
          ),
          const SectionTitle('مقاس الورق'),
          SegmentedButton<PaperSize>(
            segments: [for (final p in PaperSize.values) ButtonSegment(value: p, label: Text(p.label))],
            selected: {_c.paper},
            onSelectionChanged: (s) => setState(
              () => _c = PrinterConfig(
                kind: _c.kind,
                paper: s.first,
                address: _c.address,
                name: _c.name,
                port: _c.port,
                mode: _c.mode,
                cut: _c.cut,
              ),
            ),
          ),
          if (_c.kind == PrinterKind.bluetooth) ...[
            const SectionTitle('طابعة البلوتوث'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _c.address == null ? 'لم يتم اختيار طابعة' : 'المختارة: ${_c.name ?? ''} (${_c.address})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _scanning ? null : _scan,
                      icon: _scanning
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.bluetooth_searching),
                      label: const Text('عرض الطابعات المقترنة'),
                    ),
                    if (_status != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(_status!, style: const TextStyle(color: BrandColors.danger)),
                      ),
                    for (final d in _devices ?? const <BluetoothInfo>[])
                      ListTile(
                        leading: const Icon(Icons.print),
                        title: Text(d.name),
                        subtitle: Text(d.macAdress),
                        trailing: _c.address == d.macAdress
                            ? const Icon(Icons.check_circle, color: BrandColors.success)
                            : null,
                        onTap: () => setState(
                          () => _c = PrinterConfig(
                            kind: _c.kind,
                            paper: _c.paper,
                            address: d.macAdress,
                            name: d.name,
                            mode: _c.mode,
                            cut: _c.cut,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (_c.kind == PrinterKind.network) ...[
            const SectionTitle('الطابعة الشبكية'),
            TextField(
              controller: _ip,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'عنوان IP (مثال 192.168.1.100)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _port,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المنفذ (غالباً 9100)'),
            ),
          ],
          if (_c.kind != PrinterKind.system) ...[
            const SectionTitle('توافق الأوامر'),
            Card(
              child: Column(
                children: [
                  RadioGroup<EscPosMode>(
                    groupValue: _c.mode,
                    onChanged: (v) => setState(
                      () => _c = PrinterConfig(
                        kind: _c.kind,
                        paper: _c.paper,
                        address: _c.address,
                        name: _c.name,
                        port: _c.port,
                        mode: v!,
                        cut: _c.cut,
                      ),
                    ),
                    child: Column(
                      children: [
                        for (final m in EscPosMode.values) RadioListTile<EscPosMode>(value: m, title: Text(m.label)),
                      ],
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('قص الورق تلقائياً'),
                    subtitle: const Text('عطّله إذا كانت الطابعة بلا قاطع'),
                    value: _c.cut,
                    onChanged: (v) => setState(
                      () => _c = PrinterConfig(
                        kind: _c.kind,
                        paper: _c.paper,
                        address: _c.address,
                        name: _c.name,
                        port: _c.port,
                        mode: _c.mode,
                        cut: v,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(
                      'إذا طبعت الطابعة رموزاً غريبة جرّب وضع «أعمدة ESC *». العربية تُرسل كصورة لضمان ظهورها صحيحة.',
                      style: TextStyle(fontSize: 12, color: BrandColors.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_c.kind == PrinterKind.system)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'تستخدم خدمة الطباعة في أندرويد: طابعات Wi-Fi والطابعات المكتبية وطابعات USB المدعومة بإضافة طباعة، '
                'وخيار «حفظ كـ PDF».',
                style: TextStyle(color: BrandColors.muted),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => guard(context, _save, success: 'تم الحفظ'),
                  icon: const Icon(Icons.save),
                  label: const Text('حفظ'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _test,
                  icon: const Icon(Icons.print),
                  label: const Text('طباعة تجريبية'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
