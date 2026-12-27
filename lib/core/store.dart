import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';

typedef RecordData = Map<String, dynamic>;
typedef Library = Map<String, RecordData>;
String id(String prefix) => '$prefix${DateTime.now().microsecondsSinceEpoch}';

class LocalStore {
  final Box box;
  LocalStore(this.box);
  Library read() => {
    for (final key in box.keys) key as String: RecordData.from(box.get(key)),
  };
  Future<Either<String, Library>> write(String? key, RecordData? data) async {
    try {
      if (key == null) {
        await box.clear();
        await box.compact();
      } else if (data == null) {
        await box.delete(key);
      } else {
        await box.put(key, data);
      }
      return right(read());
    } catch (_) {
      return left('معرفناش نحفظ التغيير. راجع مساحة الموبايل.');
    }
  }
}

class StoreCubit extends Cubit<Library> {
  final LocalStore repo;
  StoreCubit(this.repo) : super(repo.read());
  Future<String?> save(String? key, [RecordData? data]) async {
    final result = await repo.write(key, data);
    return result.fold((error) => error, (next) {
      emit(next);
      return null;
    });
  }
}

extension Lookup on Library {
  RecordData get shop => this['shop'] ?? {};
  Iterable<MapEntry<String, RecordData>> items(String prefix) =>
      entries.where((e) => e.key.startsWith(prefix)).toList()
        ..sort((a, b) => b.key.compareTo(a.key));
}

class Draft extends Cubit<RecordData> {
  Draft([RecordData? initial]) : super({...?initial});
  void replace(RecordData next) => emit(next);
  void patch(RecordData values) => emit({...state, ...values});
  void set(String key, dynamic value) => patch({key: value});
}

String western(String s) => s
    .replaceAllMapped(
      RegExp('[٠-٩۰-۹]'),
      (m) => (m[0]!.codeUnitAt(0) % 16).toString(),
    )
    .replaceAll('٫', '.');
String fmt(num value) => value
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'\.?0{1,2}$' /* trailing decimal zeros */), '');
double number(dynamic value) {
  final text = western('$value').trim();
  return RegExp(r'^\d+(\.\d+)?$').hasMatch(text) && text.length <= 15
      ? double.parse(text)
      : double.nan;
}

double rounded(double v) => ((v + 2.220446049250313e-16) * 100).round() / 100;
