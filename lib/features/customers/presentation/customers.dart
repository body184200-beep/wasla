import 'dart:convert';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui.dart';
import '../../../core/export.dart';
import '../../products/presentation/products.dart';
import '../logic/messages.dart';

List<Widget> customers(BuildContext c) => [
  tile(
    'رسايل واتساب جاهزة',
    Icons.chat_outlined,
    () => open(c, 'رسايل واتساب', const Messages()),
  ),
  tile(
    'لينك واتساب وكود QR',
    Icons.link,
    () => open(c, 'لينك واتساب', const Links(true), {
      'phone': c.read<StoreCubit>().state.shop['phone'],
    }),
  ),
  tile(
    'اعمل كود QR',
    Icons.qr_code,
    () => open(c, 'اعمل كود QR', const Links(false)),
  ),
];

class Messages extends StatelessWidget {
  const Messages({super.key});
  @override
  Widget build(BuildContext c) {
    final draft = c.watch<Draft>(), d = draft.state, kind = d['kind'] ?? 0;
    return Sheet([
      Wrap(
        spacing: 8,
        children: [
          for (int i = 0; i < 3; i++)
            ChoiceChip(
              label: Text(kinds[i]),
              selected: kind == i,
              onSelected: (_) => draft.set('kind', i),
            ),
        ],
      ),
      const Field('customer', 'اسم العميل'),
      const Field('num', 'رقم الأوردر'),
      if (kind == 1) ...[
        const Field('courier', 'شركة الشحن'),
        const Field('track', 'رقم التتبع'),
        const Field('when', 'ميعاد الوصول'),
      ] else ...[
        ChooseProduct((p) => draft.patch({...p, 'selection': id('')})),
        Field('name', 'المنتج', key: ValueKey('n${d["selection"]}')),
        if (kind == 0)
          Field('price', 'الإجمالي', key: ValueKey('p${d["selection"]}')),
      ],
      CopyCard(
        message(d),
        error: (d['customer'] ?? '') == '' || (d['num'] ?? '') == ''
            ? 'اكتب اسم العميل ورقم الأوردر الأول.'
            : null,
      ),
    ]);
  }
}

class Links extends StatelessWidget {
  final bool whatsapp;
  const Links(this.whatsapp, {super.key});
  @override
  Widget build(BuildContext c) {
    final draft = c.watch<Draft>(), d = draft.state, code = d['code'] ?? '20';
    final String data = whatsapp ? link(d) ?? '' : d['text'] ?? '';
    const colors = {
      'أسود': Colors.black,
      'أخضر': ink,
      'كحلي': Color(0xff162654),
      'بنفسجي': Color(0xff50206a),
    };
    final color = colors[d['color']] ?? Colors.black;
    return Sheet([
      if (whatsapp) ...[
        Wrap(
          spacing: 8,
          children: [
            for (final rule in rules.entries)
              ChoiceChip(
                label: Text(rule.value.$1),
                selected: code == rule.key,
                onSelected: (_) => draft.set('code', rule.key),
              ),
          ],
        ),
        const Field('phone', 'رقم واتساب'),
        Text('كود الدولة $code+ • ${rules[code]!.$4}'),
      ],
      if (whatsapp) ...[
        const Text(
          'اللينك والكود بيفتحوا شات المحل. العميل بيضغط إرسال بنفسه.',
        ),
        tile(
          'ترحيب المحل التلقائي',
          Icons.waving_hand_outlined,
          () => open(c, 'ترحيب المحل', const GreetingEditor(), {
            'greeting': storeGreeting(c.read<StoreCubit>().state),
          }),
          subtitle: 'جهّز الرد وفعّله في واتساب بيزنس',
        ),
      ],
      Field(
        'text',
        whatsapp ? 'رسالة من العميل (اختياري)' : 'اكتب لينك أو نص',
        lines: 2,
      ),
      if (!whatsapp)
        Wrap(
          spacing: 6,
          children: [
            for (final e in colors.entries)
              ChoiceChip(
                avatar: CircleAvatar(backgroundColor: e.value),
                label: Text(e.key),
                selected: e.value == color,
                onSelected: (_) => draft.set('color', e.key),
              ),
          ],
        ),
      if (whatsapp && data.isEmpty)
        const Text('اكتب رقم صحيح عشان يظهر اللينك.'),
      if (whatsapp && data.isNotEmpty) ...[
        CopyCard(data),
        action('افتح واتساب', () async {
          try {
            if (await launchUrl(
              Uri.parse(data),
              mode: LaunchMode.externalApplication,
            )) {
              return;
            }
          } catch (_) {}
          if (c.mounted) tell(c, 'معرفناش نفتح اللينك، جرّب تنسخه.');
        }),
      ],
      if (utf8.encode(data).length > 2900)
        const Text('النص طويل على الكود، اختصره شوية.')
      else if (data.isNotEmpty)
        Printable(
          AspectRatio(
            aspectRatio: 1,
            child: QrImageView(
              key: ValueKey((data, color)),
              data: data,
              padding: const EdgeInsets.all(40),
              semanticsLabel: 'كود الاستجابة السريعة',
              eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: color),
              dataModuleStyle: QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: color,
              ),
            ),
          ),
        ),
    ]);
  }
}

class GreetingEditor extends StatelessWidget {
  const GreetingEditor({super.key});

  Future<void> saveAndCopy(BuildContext c) async {
    final message = (c.read<Draft>().state['greeting'] as String).trim();
    if (message.isEmpty) {
      tell(c, 'اكتب رسالة الترحيب الأول.');
      return;
    }
    if (!await persist(c, 'welcome', {'message': message}) || !c.mounted) {
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: message));
      if (c.mounted) {
        tell(c, 'اتحفظت واتنسخت. الصقها في واتساب بيزنس وفعّل الترحيب.');
      }
    } catch (_) {
      if (c.mounted) tell(c, 'اتحفظت في وصلة. حدّد النص وانسخه يدوي.');
    }
  }

  @override
  Widget build(BuildContext c) => Sheet([
    heading('الرد اللي هيوصل للعميل'),
    const Text(
      'بعد التفعيل، واتساب بيزنس بيبعت الترحيب لما العميل يبعتلك لأول مرة أو بعد 14 يوم من غير رسايل. فتح اللينك لوحده مش بيبعت رد.',
    ),
    const Field('greeting', 'رسالة المحل', lines: 5),
    action('احفظ وانسخ الترحيب', () => saveAndCopy(c), Icons.copy),
    heading('فعّله على رقم المحل'),
    const Text(
      '1. افتح واتساب بيزنس على نفس رقم اللينك، وادخل على أدوات النشاط التجاري.',
    ),
    const Text('2. اختار رسالة الترحيب وفعّل إرسال رسالة ترحيب.'),
    const Text('3. الصق النص، واختار مين يستقبل الترحيب، واضغط حفظ.'),
    const Text('لو غيّرت النص هنا، انسخه تاني وحدّثه في واتساب بيزنس.'),
  ]);
}
