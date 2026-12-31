import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';

void main() {
  const screenPadding = EdgeInsets.all(12);
  final firstLine = find.byKey(const ValueKey(1));

  /// Shows a long list in a window [windowWidth] wide.
  Future<void> pumpList(WidgetTester tester, double windowWidth) async {
    tester.view.physicalSize = Size(windowWidth, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ListView(
            padding: readablePadding(context, screenPadding),
            children: [
              for (var number = 1; number <= 30; number++)
                SizedBox(key: ValueKey(number), height: 50),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('leaves the whole width of a phone to the content', (
    tester,
  ) async {
    await pumpList(tester, 400);

    expect(tester.getRect(firstLine).left, screenPadding.left);
    expect(tester.getRect(firstLine).width, 400 - screenPadding.horizontal);
  });

  testWidgets('centers the content of a wide window', (tester) async {
    await pumpList(tester, 1600);

    expect(tester.getRect(firstLine).center.dx, 800);
    expect(tester.getRect(firstLine).width, lessThan(800));
  });

  testWidgets('lets a wide window scroll from its margins', (tester) async {
    await pumpList(tester, 1600);
    final top = tester.getRect(firstLine).top;

    await tester.dragFrom(const Offset(60, 300), const Offset(0, -40));
    await tester.pump();

    expect(tester.getRect(firstLine).top, lessThan(top));
  });
}
