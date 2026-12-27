import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'store.dart';
export 'store.dart';

export 'package:material_ui/material_ui.dart';
export 'package:flutter_bloc/flutter_bloc.dart';

const green = Color(0xff25D366),
    ink = Color(0xff073B26),
    button = Color(0xff0B6B3A);
ThemeData theme(bool dark) {
  final colors =
      ColorScheme.fromSeed(
        seedColor: button,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? green : button,
        onPrimary: dark ? ink : Colors.white,
        surface: dark ? const Color(0xff14251e) : Colors.white,
      );
  return ThemeData(
    fontFamily: 'Cairo',
    colorScheme: colors,
    scaffoldBackgroundColor: dark
        ? const Color(0xff091811)
        : const Color(0xfff4f8f5),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

void tell(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(s)));
void open(BuildContext c, String title, Widget body, [RecordData? initial]) =>
    Navigator.push(
      c,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => Draft(initial),
          child: Scaffold(
            appBar: AppBar(
              title: Text(title, style: const TextStyle(fontSize: 18)),
            ),
            body: SafeArea(child: body),
          ),
        ),
      ),
    );

class Sheet extends StatelessWidget {
  final List<Widget> children;
  const Sheet(this.children, {super.key});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.all(16),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final w in children)
              Padding(padding: const EdgeInsets.only(bottom: 14), child: w),
          ],
        ),
      ),
    ),
  );
}

Widget storeLogo(Uint8List data, double size) => Center(
  child: Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xff497f69),
      borderRadius: BorderRadius.circular(size * .2),
    ),
    clipBehavior: Clip.antiAlias,
    child: Image.memory(data, fit: BoxFit.contain),
  ),
);

Widget heading(String s) =>
    Text(s, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold));
Widget action(String title, VoidCallback? tap, [IconData? icon]) =>
    FilledButton.icon(
      onPressed: tap,
      icon: icon == null ? null : Icon(icon),
      label: Text(title, textAlign: TextAlign.center),
    );

class Field extends StatelessWidget {
  final String name, label;
  final bool numeric;
  final int lines;
  final ValueChanged<String>? onSubmitted;
  const Field(
    this.name,
    this.label, {
    this.numeric = false,
    this.lines = 1,
    this.onSubmitted,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final draft = context.read<Draft>();
    return TextFormField(
      key: ValueKey(name),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      initialValue: draft.state[name]?.toString(),
      maxLines: lines,
      onFieldSubmitted: onSubmitted,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      textDirection: numeric ? TextDirection.ltr : null,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [
        TextInputFormatter.withFunction(
          (old, v) => v.copyWith(text: western(v.text)),
        ),
      ],
      decoration: InputDecoration(
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      onChanged: (v) => draft.set(name, v.trim()),
    );
  }
}

Widget tile(
  String title,
  IconData icon,
  VoidCallback tap, {
  Widget? leading,
  String? subtitle,
}) => Card(
  margin: EdgeInsets.zero,
  elevation: 0,
  clipBehavior: Clip.antiAlias,
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    leading:
        leading ??
        CircleAvatar(
          backgroundColor: const Color(0xffdcf9e6),
          foregroundColor: button,
          child: Icon(icon),
        ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    subtitle: subtitle == null ? null : Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: tap,
  ),
);
