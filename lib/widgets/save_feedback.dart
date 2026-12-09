import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/native_service.dart';

/// Umpan balik setelah absensi tersimpan.
///
/// Di Android memakai Toast dan getar native lewat Platform Channel (P10).
/// Di platform lain (atau jika channel gagal) memakai SnackBar biasa.
Future<void> showSavedFeedback(BuildContext context, String message) async {
  final native = context.read<NativeService>();
  final messenger = ScaffoldMessenger.of(context);

  final toastShown = await native.showToast(message);
  if (toastShown) {
    await native.vibrate();
  } else {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
