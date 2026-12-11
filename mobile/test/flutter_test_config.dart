import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Flutter runs this before every test file under `test/`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // The golden images are made on Linux, by the Mobile CI workflow with
  // "update goldens" ticked: a picture made on Windows differs in its edges.
  if (autoUpdateGoldenFiles && !Platform.isLinux) {
    throw StateError(
      'Golden images are made on Linux: run the Mobile CI workflow on GitHub '
      'with "update goldens" ticked and put the images it offers in place.',
    );
  }

  final comparator = goldenFileComparator;
  if (comparator is LocalFileComparator) {
    goldenFileComparator = _TolerantGoldenComparator(
      // Any file name works; only its folder is used to find the goldens.
      comparator.basedir.resolve('golden_test.dart'),
      // On Linux, where the images are made, only a trace of difference
      // passes. Elsewhere text edges are smoothed differently, more so on a
      // page full of text; a real change (a missing card, a new colour) is
      // still far larger.
      tolerance: Platform.isLinux ? 0.01 : 0.03,
    );
  }

  await testMain();
}

/// Accepts a small share of differing pixels, set by [tolerance].
class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile, {required this.tolerance});

  /// Share of pixels that may differ: 0.01 is 1 %.
  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );

    if (result.passed || result.diffPercent <= tolerance) return true;

    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }
}
