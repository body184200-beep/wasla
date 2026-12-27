import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

import 'core/ui.dart';
import 'features/invoices/presentation/invoices.dart';
import 'features/customers/presentation/customers.dart';
import 'features/ads/presentation/ads.dart';
import 'features/pricing/presentation/pricing.dart';
import 'features/products/presentation/products.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Wasla(await openStore()));
}

Future<LocalStore> openStore({String name = 'wasla'}) async {
  // Hive uses IndexedDB in browsers and a private directory on mobile.
  if (!kIsWeb) {
    Hive.init((await getApplicationSupportDirectory()).path);
  }
  return LocalStore(await Hive.openBox(name));
}

class Wasla extends StatelessWidget {
  final LocalStore store;
  const Wasla(this.store, {super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => StoreCubit(store),
    child: Builder(
      builder: (c) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'وصلة',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: theme(false),
        darkTheme: theme(true),
        themeMode: ThemeMode
            .values[c.watch<StoreCubit>().state['prefs']?['mode'] ?? 0],
        home: const Home(),
      ),
    ),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int index = 0;
  static const labels = ['الأدوات', 'الفواتير', 'المنتجات', 'الإعدادات'];
  static const icons = [
    Icons.dashboard_outlined,
    Icons.receipt_long_outlined,
    Icons.inventory_2_outlined,
    Icons.settings_outlined,
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: [
        const Tools(),
        const History(),
        const Products(),
        const Settings(),
      ][index],
    ),
    bottomNavigationBar: SafeArea(
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        child: Row(
          children: [
            for (int i = 0; i < 4; i++)
              Expanded(
                child: Semantics(
                  selected: index == i,
                  button: true,
                  child: InkWell(
                    onTap: () => setState(() => index = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: i == index ? green : Colors.transparent,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Icon(
                              icons[i],
                              color: i == index ? ink : null,
                            ),
                          ),
                          Text(
                            labels[i],
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class Tools extends StatelessWidget {
  const Tools({super.key});
  @override
  Widget build(BuildContext c) {
    final shop = c.watch<StoreCubit>().state.shop;
    return Sheet([
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.link_rounded, color: green, size: 38),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'وصلة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              shop['name'] ?? 'اختار الأداة اللي محتاجها',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
      heading('التسعير'),
      ...pricing(c),
      heading('اعرض منتجك'),
      tile(
        'إعلان وكابشن',
        Icons.campaign_outlined,
        () => open(c, 'إعلان وكابشن', const Ads()),
      ),
      tile(
        'ضغط الصور',
        Icons.photo_size_select_large,
        () => open(c, 'ضغط الصور', const Compressor()),
      ),
      heading('كلّم عميلك'),
      ...customers(c),
      heading('بعد الأوردر'),
      tile('فاتورة جديدة', Icons.receipt_long_outlined, () => createInvoice(c)),
    ]);
  }
}
