import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/widgets/compact_tab_bar.dart';

void main() {
  Future<void> pumpBar(
    WidgetTester tester, {
    double width = 360,
    bool showNames = true,
    int selectedIndex = 0,
    ValueChanged<int>? onSelected,
    void Function(int, Offset)? onContextMenu,
  }) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = Size(width, 700);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: CompactTabBar(
                destinations: [
                  for (var i = 0; i < 6; i++)
                    NavigationDestination(
                      icon: const Icon(Icons.radio, size: 32),
                      label: 'Tab $i',
                    ),
                ],
                selectedIndex: selectedIndex,
                onSelected: onSelected ?? (_) {},
                onContextMenu: onContextMenu ?? (_, _) {},
                showNames: showNames,
                moreLabel: 'More',
                keyboardVisible: MediaQuery.viewInsetsOf(context).bottom > 0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('bottom tabs reserve the rightmost slot for overflow', (
    tester,
  ) async {
    int? selected;
    await pumpBar(tester, onSelected: (index) => selected = index);
    expect(find.text('Tab 3'), findsOneWidget);
    expect(find.text('Tab 4'), findsNothing);
    expect(
      tester.getCenter(find.text('More')).dx,
      greaterThan(tester.getCenter(find.text('Tab 3')).dx),
    );
    await tester.tap(find.text('Tab 1'));
    expect(selected, 1);
    await tester.tap(find.byType(PopupMenuButton<int>));
    await tester.pumpAndSettle();
    expect(find.text('Tab 4'), findsOneWidget);
    await tester.tap(find.text('Tab 5'));
    await tester.pumpAndSettle();
    expect(selected, 5);

    await pumpBar(tester, selectedIndex: 5);
    await tester.tap(find.byType(PopupMenuButton<int>));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Tab 5')).style?.fontWeight,
      FontWeight.bold,
    );
  });

  testWidgets('exact fit and icon-only layout do not need overflow', (
    tester,
  ) async {
    await pumpBar(tester, width: 432);
    expect(find.text('Tab 5'), findsOneWidget);
    expect(find.byType(PopupMenuButton<int>), findsNothing);
    await pumpBar(tester, width: 431);
    expect(find.byType(PopupMenuButton<int>), findsOneWidget);

    await pumpBar(tester, width: 336, showNames: false);
    expect(find.byType(PopupMenuButton<int>), findsNothing);
    expect(find.byIcon(Icons.radio), findsNWidgets(6));
    expect(find.text('Tab 0'), findsNothing);
    await pumpBar(tester, width: 335, showNames: false);
    expect(find.byType(PopupMenuButton<int>), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('very narrow layouts keep every tab accessible in More', (
    tester,
  ) async {
    await pumpBar(tester, width: 140);
    expect(find.byIcon(Icons.radio), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<int>));
    await tester.pumpAndSettle();
    expect(find.byType(PopupMenuItem<int>), findsNWidgets(6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard hides bottom tabs and closing it restores them', (
    tester,
  ) async {
    await pumpBar(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pump();
    expect(find.byIcon(Icons.radio), findsNothing);
    expect(find.byType(PopupMenuButton<int>), findsNothing);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(find.byIcon(Icons.radio), findsNWidgets(4));
    expect(find.byType(PopupMenuButton<int>), findsOneWidget);
  });

  testWidgets('bottom navigation respects the system bottom inset', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    tester.view.padding = const FakeViewPadding(bottom: 24);
    await pumpBar(tester);
    expect(tester.getRect(find.byType(Row)).bottom, 676);
  });

  testWidgets('long press retains tab context actions', (tester) async {
    int? contextIndex;
    await pumpBar(tester, onContextMenu: (index, _) => contextIndex = index);
    await tester.longPress(find.text('Tab 2'));
    expect(contextIndex, 2);
    await tester.tap(find.byType(PopupMenuButton<int>));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Tab 5'));
    expect(contextIndex, 5);
  });
}
