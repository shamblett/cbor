/*
 * Package : Cbor
 * Author : S. Hamblett <steve.hamblett@linux.com>
 * Date   : 04/01/2022
 * Copyright :  S.Hamblett
 */
import 'package:convert/convert.dart';

import 'package:cbor/cbor.dart';
import 'package:cbor/simple.dart' as simple;
import 'package:test/test.dart';

void main() {
  group('DateTime conversion tests', () {
    test('With 0 ms', () {
      expect(
        CborDateTimeString(DateTime.utc(2013, 3, 21, 20, 4, 0)).toString(),
        '2013-03-21T20:04:00Z',
      );
    });

    test('With 200 ms', () {
      expect(
        CborDateTimeString(DateTime.utc(2013, 3, 21, 20, 4, 0, 200)).toString(),
        '2013-03-21T20:04:00.2Z',
      );
    });

    test('With 200.5 ms', () {
      expect(
        CborDateTimeString(DateTime.utc(2013, 3, 21, 20, 4, 0, 200, 500))
            .toString(),
        '2013-03-21T20:04:00.2005Z',
      );
    });

    test('Local DateTime preserves its instant after encoding', () {
      final value = DateTime.fromMicrosecondsSinceEpoch(1793559660195927);
      final encoded = simple.cbor.encode({'t': value});
      final decoded = cborDecode(encoded) as CborMap;
      final timestamp = decoded[CborString('t')]! as CborDateTimeString;

      expect(timestamp.tags, [CborTag.dateTimeString]);
      expect(
        DateTime.parse(timestamp.toString()).microsecondsSinceEpoch,
        value.microsecondsSinceEpoch,
      );
    });

    test('Microseconds survive when milliseconds are zero', () {
      final value = DateTime.utc(2026, 11, 1, 19, 1, 0, 0, 927);
      final encoded = cborEncode(CborDateTimeString(value));
      final decoded = cborDecode(encoded) as CborDateTimeString;

      expect(decoded.toString(), '2026-11-01T19:01:00.000927Z');
      expect(
        decoded.toDateTime().microsecondsSinceEpoch,
        value.microsecondsSinceEpoch,
      );
    });

    test('DateTime encoding preserves local fields and fractional seconds', () {
      for (final month in [1, 7, 11]) {
        for (final fraction in [0, 1, 927, 1000, 195927, 999999]) {
          final utc = DateTime.utc(2026, month, 1, 19, 1, 0, 0, fraction);
          for (final value in [utc, utc.toLocal()]) {
            final decoded =
                cborDecode(simple.cbor.encode(value)) as CborDateTimeString;
            final timestamp = decoded.toString();
            final parsed = DateTime.parse(timestamp);

            expect(decoded.tags, [CborTag.dateTimeString]);
            expect(parsed.microsecondsSinceEpoch, value.microsecondsSinceEpoch);
            expect(
              timestamp.substring(0, 19),
              value.toIso8601String().substring(0, 19),
            );
          }
        }
      }
    });

    test('Epoch date times preserve microseconds', () {
      for (final fraction in [0, 1, 500, 927, 1000, 195927, 999999]) {
        for (final year in [1905, 1969, 2026, 2241]) {
          final value = DateTime.utc(year, 11, 1, 19, 1, 0, 0, fraction);
          final decoded = cborDecode(
            cborEncode(CborValue(value, dateTimeEpoch: true)),
          );

          expect(
            decoded,
            fraction == 0 ? isA<CborDateTimeInt>() : isA<CborDateTimeFloat>(),
          );
          expect(decoded.toObject(), value);
          expect(CborDateTimeFloat(value).toDateTime(), value);
        }
      }
    });

    test('Epoch fractions round only once near 2^32 seconds', () {
      for (final sign in [-1, 1]) {
        for (final us in [
          4294967296001000,
          4294967296000011,
          8589934591999999,
        ]) {
          final value = DateTime.fromMicrosecondsSinceEpoch(
            sign * us,
            isUtc: true,
          );
          final encoded = cborEncode(CborValue(value, dateTimeEpoch: true));

          expect(cborDecode(encoded).toObject(), value);
        }
      }
    });

    test('Late epoch dates keep their millisecond encoding', () {
      final value = DateTime.utc(5000, 1, 1, 0, 0, 0, 1);
      final expected = CborDateTimeFloat.fromSecondsSinceEpoch(
        value.millisecondsSinceEpoch / 1000,
      );
      final encoded = cborEncode(CborValue(value, dateTimeEpoch: true));

      expect(encoded, cborEncode(expected));
      expect(cborEncode(CborDateTimeFloat(value)), encoded);
      expect(cborDecode(encoded).toObject(), value);
      expect(
        CborValue(DateTime.utc(5000), dateTimeEpoch: true),
        isA<CborDateTimeInt>(),
      );
    });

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

    test('With timezone', () {
      expect(
        CborDateTimeString(
          DateTime(2013, 3, 21, 20, 4, 0),
          timeZoneOffset: Duration(hours: 2, minutes: 30),
        ).toString(),
        '2013-03-21T20:04:00+02:30',
      );
    });
  });
}
