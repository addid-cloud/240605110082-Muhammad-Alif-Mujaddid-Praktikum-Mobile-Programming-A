import 'package:sembast_web/sembast_web.dart';

Future<Database> openMemoriesDatabase() =>
    openLocalDatabase('jelajah_memories_v1');

Future<Database> openLocalDatabase(String name) =>
    databaseFactoryWeb.openDatabase(name);
