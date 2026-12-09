import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

Future<Database> openMemoriesDatabase() =>
    openLocalDatabase('jelajah_memories_v1');

Future<Database> openLocalDatabase(String name) async {
  final directory = await getApplicationDocumentsDirectory();
  return databaseFactoryIo.openDatabase('${directory.path}/$name.db');
}
