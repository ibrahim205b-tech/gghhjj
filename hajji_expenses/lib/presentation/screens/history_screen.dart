import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'expense_details_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _q = TextEditingController();
  String? _category;
  DateTimeRange? _range;
  int? _min;
  int? _max;
  bool _showCancelled = true;

  String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<List<Expense>> _load() => ref
      .read(appProvider)
      .services
      .expenses
      .search(
        ExpenseQuery(
          text: _q.text,
          categoryId: _category,
          from: _range == null ? null : _ymd(_range!.start),
          to: _range == null ? null : _ymd(_range!.end),
          minAmount: _min,
          maxAmount: _max,
          includeCancelled: _showCancelled,
          limit: 1000,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final version = ref.watch(appProvider.select((s) => s.version));
    final cats = ref.watch(allCategoriesProvider).value ?? const [];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: TextField(
            controller: _q,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'بحث باسم الصرف أو الملاحظات أو رقم العملية',
              suffixIcon: _q.text.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(_q.clear)),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              PopupMenuButton<String>(
                onSelected: (v) => setState(() => _category = v.isEmpty ? null : v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: '', child: Text('كل الفئات')),
                  for (final c in cats) PopupMenuItem(value: c.id, child: Text(c.name)),
                ],
                child: Chip(
                  avatar: const Icon(Icons.category_outlined, size: 18),
                  label: Text(
                    _category == null
                        ? 'الفئة'
                        : cats.where((c) => c.id == _category).map((c) => c.name).firstOrNull ?? '',
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ActionChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(_range == null ? 'التاريخ' : '${_ymd(_range!.start)} ← ${_ymd(_range!.end)}'),
                onPressed: () async {
                  final r = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2024),
                    lastDate: DateTime.now(),
                    initialDateRange: _range,
                  );
                  setState(() => _range = r);
                },
              ),
              const SizedBox(width: 6),
              ActionChip(
                avatar: const Icon(Icons.payments_outlined, size: 18),
                label: Text(
                  _min == null && _max == null
                      ? 'المبلغ'
                      : '${_min == null ? '' : groupDigits(_min!)} – ${_max == null ? '' : groupDigits(_max!)}',
                ),
                onPressed: _amountFilter,
              ),
              const SizedBox(width: 6),
              FilterChip(
                label: const Text('إظهار الملغاة'),
                selected: _showCancelled,
                onSelected: (v) => setState(() => _showCancelled = v),
              ),
              if (_category != null || _range != null || _min != null || _max != null) ...[
                const SizedBox(width: 6),
                TextButton(
                  onPressed: () => setState(() {
                    _category = null;
                    _range = null;
                    _min = null;
                    _max = null;
                  }),
                  child: const Text('مسح الفلاتر'),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Expense>>(
            key: ValueKey('${_q.text}|$_category|$_range|$_min|$_max|$_showCancelled|$version'),
            future: _load(),
            builder: (context, snap) {
              if (snap.hasError) return EmptyView(icon: Icons.error_outline, title: errorText(snap.error!));
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final list = snap.data!;
              if (list.isEmpty) {
                return const EmptyView(icon: Icons.search_off_rounded, title: 'لا توجد عمليات مطابقة');
              }
              final total = list.where((e) => !e.isCancelled).fold<int>(0, (a, e) => a + e.amount);
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                children: [
                  Text(
                    '${list.length} عملية · المجموع (بدون الملغاة) ${money(total)}',
                    style: const TextStyle(color: BrandColors.muted, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  for (final e in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ExpenseTile(
                        e,
                        onTap: () =>
                            Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseDetailsScreen(id: e.id))),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _amountFilter() async {
    final min = TextEditingController(text: _min == null ? '' : groupDigits(_min!));
    final max = TextEditingController(text: _max == null ? '' : groupDigits(_max!));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تصفية حسب المبلغ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: min,
              keyboardType: TextInputType.number,
              inputFormatters: [AmountInputFormatter()],
              decoration: const InputDecoration(labelText: 'من'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: max,
              keyboardType: TextInputType.number,
              inputFormatters: [AmountInputFormatter()],
              decoration: const InputDecoration(labelText: 'إلى'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تطبيق')),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _min = parseAmount(min.text);
        _max = parseAmount(max.text);
      });
    }
  }
}
