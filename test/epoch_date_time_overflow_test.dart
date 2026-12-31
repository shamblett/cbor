import 'package:cbor/cbor.dart';
import 'package:convert/convert.dart';
import 'package:test/test.dart';

void main() {
  test('An epoch date time outside the int range keeps its value', () {
    for (final (encoded, value) in [
      ('c11bffffffffffffffff', BigInt.parse('18446744073709551615')),
      ('c13bffffffffffffffff', BigInt.parse('-18446744073709551616')),
    ]) {
      final decoded = cbor.decode(hex.decode(encoded));
      expect((decoded as CborInt).toBigInt(), value);
      expect(decoded.tags, [CborTag.epochDateTime]);
      expect(hex.encode(cbor.encode(decoded)), encoded);
    }
  });
}
