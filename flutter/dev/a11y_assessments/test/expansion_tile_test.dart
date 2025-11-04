// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/use_cases/expansion_tile.dart';
import 'test_utils.dart';

void main() {
  testWidgets('expansion tile can run', (WidgetTester tester) async {
    await pumpsUseCase(tester, ExpansionTileUseCase());
    expect(find.byType(ExpansionTile), findsExactly(3));
  });

  testWidgets('expansion tile has one h1 tag', (WidgetTester tester) async {
    await pumpsUseCase(tester, ExpansionTileUseCase());
    final Finder findHeadingLevelOnes = find.bySemanticsLabel('ExpansionTile Demo');
    await tester.pumpAndSettle();
    expect(findHeadingLevelOnes, findsOne);
  });
}
