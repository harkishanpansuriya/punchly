import 'dart:io';
import 'dart:typed_data';

import 'package:media_store_plus/media_store_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'backup_service.dart';

/// Saves [bytes] as [name] in Download/Punchly.
Future<void> saveToDownloads(String name, Uint8List bytes) async {
  final temp = await getTemporaryDirectory();
  final file = await File('${temp.path}/$name').writeAsBytes(bytes, flush: true);
  await initAutoBackup();
  final saved = await MediaStore().saveFile(
    tempFilePath: file.path,
    dirType: DirType.download,
    dirName: DirName.download,
  );
  if (saved == null || !saved.isSuccessful) throw const FileSystemException('Could not save the file.');
}
