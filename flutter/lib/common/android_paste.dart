import 'package:flutter/services.dart';

// Keep a single input operation well below Android's IPC transaction limit.
const androidPasteLimit = 128 * 1024;

Future<String?> pasteAndroidText({
  required bool Function() canSend,
  required Future<void> Function(String) send,
}) async {
  if (!canSend()) return null;
  try {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!canSend()) return null;
    final text = data?.text?.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (text == null || text.isEmpty) return '请先在电脑上复制文字';
    if (text.length > androidPasteLimit) return '文字太长，请分段粘贴';
    await send(text);
    return null;
  } catch (_) {
    return '粘贴失败，请重新复制文字后再试';
  }
}
