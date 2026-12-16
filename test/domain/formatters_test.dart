import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/utils/formatters.dart';
import 'package:voidfit/core/utils/parsing.dart';

void main() {
  test('formatNumber drops trailing zeros', () {
    expect(formatNumber(64.0), '64');
    expect(formatNumber(64.25), '64.3');
    expect(formatNumber(64.04), '64');
    expect(formatNumber(120, maxDecimals: 0), '120');
  });

  test('formatSigned', () {
    expect(formatSigned(0.4), '+0.4');
    expect(formatSigned(-1.2), '−1.2');
    expect(formatSigned(0.01), '0');
  });

  test('parseDecimal accepts comma decimals', () {
    expect(parseDecimal('64,5'), 64.5);
    expect(parseDecimal(' 70 '), 70);
    expect(parseDecimal('abc'), isNull);
  });
}
