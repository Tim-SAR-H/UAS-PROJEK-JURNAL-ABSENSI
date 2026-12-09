// Widget test pemilih status kehadiran 2x2.
import 'package:absensi/widgets/status_stamp_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menekan tombol status mengganti pilihan status aktif', (
    tester,
  ) async {
    var selected = 'Hadir';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => StatusStampSelector(
              selected: selected,
              onChanged: (s) => setState(() => selected = s),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(StatusStamp), findsNWidgets(4));
    expect(find.text('Sakit'), findsOneWidget);

    await tester.tap(find.text('Sakit'));
    await tester.pump();

    expect(selected, 'Sakit');
  });
}
