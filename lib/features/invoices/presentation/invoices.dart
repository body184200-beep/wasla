import '../../../core/ui.dart';
import '../../../core/export.dart';
import '../../products/presentation/products.dart';
import '../logic/invoice.dart';

void createInvoice(BuildContext c, [RecordData? copy]) => open(
  c,
  'فاتورة جديدة',
  const InvoiceEditor(),
  newInvoice(c.read<StoreCubit>().state, copy),
);

class History extends StatelessWidget {
  const History({super.key});
  @override
  Widget build(BuildContext c) {
    final entries = c.watch<StoreCubit>().state.items('i:');
    return Sheet([
      heading('فواتيري'),
      action('فاتورة جديدة', () => createInvoice(c), Icons.add),
      if (entries.isEmpty) const Text('الفواتير اللي بتحفظها هتلاقيها هنا.'),
      for (final e in entries)
        tile(
          'فاتورة \u2066${e.value["num"]}\u2069 • ${fmt(Invoice(e.value).total)} جنيه',
          Icons.receipt_long,
          () => open(c, 'تفاصيل الفاتورة', SavedInvoice(e)),
          subtitle: '${e.value["date"]}  ${e.value["customer"] ?? ""}',
        ),
    ]);
  }
}

class SavedInvoice extends StatelessWidget {
  final MapEntry<String, RecordData> entry;
  const SavedInvoice(this.entry, {super.key});
  @override
  Widget build(BuildContext c) => Sheet([
    Receipt(Invoice(entry.value)),
    action('اعمل نسخة', () => createInvoice(c, entry.value), Icons.copy),
    TextButton(
      onPressed: () => remove(c, entry.key, pop: true),
      child: const Text('امسح الفاتورة'),
    ),
  ]);
}

class InvoiceEditor extends StatelessWidget {
  const InvoiceEditor({super.key});
  @override
  Widget build(BuildContext c) {
    final draft = c.watch<Draft>(), invoice = Invoice(draft.state);
    return Sheet([
      const Field('store', 'اسم المحل'),
      const Field('customer', 'اسم العميل (اختياري)'),
      const Field('num', 'رقم الفاتورة'),
      const Field('date', 'التاريخ'),
      heading('المنتجات'),
      for (final line in invoice.lines)
        LineEditor(line.key, key: ValueKey(line.key)),
      ChooseProduct(draft.addLine),
      TextButton.icon(
        onPressed: () => draft.addLine(),
        icon: const Icon(Icons.add),
        label: const Text('ضيف منتج يدوي'),
      ),
      const Field('ship', 'الشحن (اختياري)', numeric: true),
      heading('معاينة الفاتورة'),
      Receipt(invoice),
      action('احفظ في الفواتير', () async {
        final current = Invoice(draft.state);
        if (current.error != null) {
          tell(c, current.error!);
          return;
        }
        if (await persist(c, id('i:'), current.data) && c.mounted) {
          Navigator.pop(c);
          tell(c, 'اتحفظت الفاتورة');
        }
      }, Icons.save_outlined),
    ]);
  }
}

class LineEditor extends StatelessWidget {
  final String k;
  const LineEditor(this.k, {super.key});
  @override
  Widget build(BuildContext c) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        spacing: 12,
        children: [
          Field('$k-name', 'اسم المنتج'),
          Field('$k-qty', 'الكمية', numeric: true),
          Field('$k-price', 'سعر القطعة', numeric: true),
          TextButton.icon(
            onPressed: () => c.read<Draft>().dropLine(k),
            icon: const Icon(Icons.delete_outline),
            label: const Text('شيل المنتج'),
          ),
        ],
      ),
    ),
  );
}

class Receipt extends StatelessWidget {
  final Invoice invoice;
  const Receipt(this.invoice, {super.key});
  @override
  Widget build(BuildContext context) {
    final d = invoice.data;
    return Printable(
      error: invoice.error,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(color: green, height: 7),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (d['logo'] != null) storeLogo(d['logo'], 70),
                Text(
                  d['store'] ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
                if (d['phone'] != null) Text(d['phone']),
                Text('فاتورة رقم \u2066${d["num"]}\u2069'),
                Text(d['date']),
                if ((d['customer'] ?? '') != '')
                  Text('العميل: ${d["customer"]}'),
                const Divider(color: green),
                for (final l in invoice.lines.where((l) => l.valid)) ...[
                  Text(
                    l.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '\u2066${fmt(l.qty)} × ${fmt(l.price)} = ${fmt(l.total)}\u2069 جنيه',
                  ),
                  const Divider(color: Color(0xffdde5e0)),
                ],
                Text('المجموع الفرعي    ${fmt(invoice.subtotal)} جنيه'),
                Text(
                  'الشحن    ${invoice.ship == 0 ? "مجاني" : "${fmt(invoice.ship)} جنيه"}',
                ),
                const SizedBox(height: 10),
                Container(
                  color: const Color(0xffdcf9e6),
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'الإجمالي    ${fmt(invoice.total)} جنيه',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('شكراً لتعاملك معنا', textAlign: TextAlign.center),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
