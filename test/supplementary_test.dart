/*
 * Package : Cbor
 * Author : S. Hamblett <steve.hamblett@linux.com>
 * Date   : 04/01/2022
 * Copyright :  S.Hamblett
 */

import 'dart:typed_data';

import 'package:cbor/cbor.dart';
import 'package:test/test.dart';

void main() {
  group('Known patterns', () {
    test('Pattern 1  -> ', () {
      final encoded = cbor.encode(
        CborMap({
          CborString('p16'): CborSmallInt(16),
          CborString('uni'): CborString(
            '\u901A\u8A0A\u9023\u63A5\u57E0 (COM1)',
          ),
          CborString('n1'): CborSmallInt(-1),
          CborString('ascii'): CborString('hello'),
          CborString('nil'): CborNull(),
          CborString('empty_arr'): CborList([]),
          CborString('p65535'): CborSmallInt(65535),
          CborString('bin'): CborBytes([0x31, 0x32, 0x55]),
          CborString('n2G'): CborSmallInt(-2147483648),
          CborString('p1'): CborSmallInt(1),
          CborString('n65535'): CborSmallInt(-65535),
          CborString('n16'): CborSmallInt(-16),
          CborString('zero'): CborSmallInt(0),
          CborString('arr'): CborList([
            CborSmallInt(1),
            CborSmallInt(2),
            CborSmallInt(3),
          ]),
          CborString('obj'): CborMap({CborString('foo'): CborString('bar')}),
          CborString('bfalse'): CborBool(false),
          CborString('p255'): CborSmallInt(255),
          CborString('p2G'): CborSmallInt(2147483648),
          CborString('n255'): CborSmallInt(-255),
          CborString('btrue'): CborBool(true),
        }),
      );

      expect(encoded, [
        0xB4,
        0x63,
        0x70,
        0x31,
        0x36,
        0x10,
        0x63,
        0x75,
        0x6E,
        0x69,
        0x76,
        0xE9,
        0x80,
        0x9A,
        0xE8,
        0xA8,
        0x8A,
        0xE9,
        0x80,
        0xA3,
        0xE6,
        0x8E,
        0xA5,
        0xE5,
        0x9F,
        0xA0,
        0x20,
        0x28,
        0x43,
        0x4F,
        0x4D,
        0x31,
        0x29,
        0x62,
        0x6E,
        0x31,
        0x20,
        0x65,
        0x61,
        0x73,
        0x63,
        0x69,
        0x69,
        0x65,
        0x68,
        0x65,
        0x6C,
        0x6C,
        0x6F,
        0x63,
        0x6E,
        0x69,
        0x6C,
        0xF6,
        0x69,
        0x65,
        0x6D,
        0x70,
        0x74,
        0x79,
        0x5F,
        0x61,
        0x72,
        0x72,
        0x80,
        0x66,
        0x70,
        0x36,
        0x35,
        0x35,
        0x33,
        0x35,
        0x19,
        0xFF,
        0xFF,
        0x63,
        0x62,
        0x69,
        0x6E,
        0x43,
        0x31,
        0x32,
        0x55,
        0x63,
        0x6E,
        0x32,
        0x47,
        0x3A,
        0x7F,
        0xFF,
        0xFF,
        0xFF,
        0x62,
        0x70,
        0x31,
        0x01,
        0x66,
        0x6E,
        0x36,
        0x35,
        0x35,
        0x33,
        0x35,
        0x39,
        0xFF,
        0xFE,
        0x63,
        0x6E,
        0x31,
        0x36,
        0x2F,
        0x64,
        0x7A,
        0x65,
        0x72,
        0x6F,
        0x00,
        0x63,
        0x61,
        0x72,
        0x72,
        0x83,
        0x01,
        0x02,
        0x03,
        0x63,
        0x6F,
        0x62,
        0x6A,
        0xA1,
        0x63,
        0x66,
        0x6F,
        0x6F,
        0x63,
        0x62,
        0x61,
        0x72,
        0x66,
        0x62,
        0x66,
        0x61,
        0x6C,
        0x73,
        0x65,
        0xF4,
        0x64,
        0x70,
        0x32,
        0x35,
        0x35,
        0x18,
        0xFF,
        0x63,
        0x70,
        0x32,
        0x47,
        0x1A,
        0x80,
        0x00,
        0x00,
        0x00,
        0x64,
        0x6E,
        0x32,
        0x35,
        0x35,
        0x38,
        0xFE,
        0x65,
        0x62,
        0x74,
        0x72,
        0x75,
        0x65,
        0xF5,
      ]);
    });
  });

  group('Error handling', () {
    test('No input', () {
      expect(() => cbor.decode([]), throwsException);
    });

    test('Random bytes', () {
      expect(() => cbor.decode([0xcd, 0xfe, 0x00]), throwsException);
    });

    test('Premature termination', () {
      expect(() => cbor.decode([0x44, 0x01, 0x02, 0x03]), throwsException);
    });

    test('Premature termination after a complete item', () {
      // 1, then each of these items cut short.
      final truncated = [
        [0x19, 0x01], // uint with 1 of its 2 bytes
        [0x44, 0x01, 0x02, 0x03], // byte string with 3 of its 4 bytes
        [0x82, 0x01], // array with 1 of its 2 items
        [0xbf, 0x01, 0x02], // indefinite map with no break
        [0xc0], // tag with no content
      ];
      for (final item in truncated) {
        expect(
          () => cbor.decode([0x01, ...item]),
          throwsA(isA<CborMalformedException>()),
          reason: '$item',
        );
      }
    });

    test('Premature termination of a stream', () async {
      // 1, then an array with 1 of its 2 items.
      final stream = Stream.value([0x01, 0x82, 0x01]).transform(cbor.decoder);
      await expectLater(
        stream,
        emitsInOrder([
          CborSmallInt(1),
          emitsError(isA<CborMalformedException>()),
        ]),
      );
    });

    test('Malformed input offset', () {
      // 1, then a reserved additional info value at offset 1.
      expect(
        () => cbor.decode([0x01, 0x1c]),
        throwsA(
          isA<CborMalformedException>()
              .having((e) => e.offset, 'offset', 1)
              .having((e) => e.source, 'source', isNull)
              .having(
                (e) => e.toString(),
                'toString',
                'Malformed CBOR at 1: Invalid CBOR additional info',
              ),
        ),
      );
    });

    test('Tag with a break as its content', () {
      // Each input, and the offset of the bad break.
      final malformed = {
        [0x9f, 0xc0, 0xff]: 2, // indefinite array
        [0x9f, 0x01, 0xc0, 0xff]: 3, // indefinite array after an item
        [0x9f, 0xc0, 0xc1, 0xff]: 3, // two tags
        [0xbf, 0xc0, 0xff]: 2, // indefinite map
        [0xbf, 0x01, 0xc0, 0xff]: 3, // indefinite map in place of a value
        [0xbf, 0x01, 0x02, 0xc0, 0xff]: 4, // indefinite map after an entry
        [0x5f, 0xc0, 0xff]: 2, // indefinite byte string
        [0x7f, 0xc0, 0xff]: 2, // indefinite text string
        [0x82, 0x9f, 0xc0, 0xff, 0x01]: 3, // nested indefinite array
        [0xc0, 0xff]: 1, // top level
      };
      malformed.forEach((input, offset) {
        expect(
          () => cbor.decode(input),
          throwsA(
            isA<CborMalformedException>()
                .having((e) => e.offset, 'offset', offset)
                .having((e) => e.message, 'message', 'Unexpected break'),
          ),
          reason: '$input',
        );
      });
    });

    test('Tagged chunk in an indefinite length string', () {
      final malformed = [
        [0x5f, 0xc0, 0x41, 0x00, 0xff], // byte string
        [0x5f, 0x41, 0x00, 0xc0, 0x41, 0x00, 0xff], // second chunk
        [0x7f, 0xc0, 0x61, 0x61, 0xff], // text string
      ];
      for (final input in malformed) {
        expect(
          () => cbor.decode(input),
          throwsA(
            isA<CborMalformedException>().having((e) => e.offset, 'offset', 0),
          ),
          reason: '$input',
        );
      }
    });

    test('Tagged items in indefinite length items', () {
      final wellFormed = [
        [0x9f, 0xc1, 0x01, 0xff], // tagged array item
        [0xbf, 0x01, 0xc1, 0x02, 0xff], // tagged map value
        [0x9f, 0xd8, 0x64, 0x9f, 0xff, 0xff], // tagged empty array
        [0xd8, 0x64, 0x5f, 0x41, 0x00, 0xff], // tag on the whole string
      ];
      for (final input in wellFormed) {
        expect(cbor.encode(cbor.decode(input)), input, reason: '$input');
      }
    });

    test('Cyclic reference', () {
      final list = CborList([]);
      list.add(list);

      expect(() => cbor.encode(list), throwsA(isA<CborCyclicError>()));
    });
  });

  group('Bignum', () {
    test('Big Num Positive', () {
      final test = BigInt.from(922337203685477580767.0);
      expect(cbor.decode(cbor.encode(CborBigInt(test))).toObject(), test);
    });

    test('Big Num Negative', () {
      final test = BigInt.from(-922337203685477580767.0);
      expect(cbor.decode(cbor.encode(CborBigInt(test))).toObject(), test);
    });
  });

  group('constructor', () {
    test('Test 1', () {
      expect(
        CborValue([
          {'a': 'b'},
          null,
          [1, 2, 3],
          Uint8List.fromList([1, 2, 3]),
          DateTime.fromMillisecondsSinceEpoch(2000),
        ], dateTimeEpoch: true),
        CborList([
          CborMap({CborString('a'): CborString('b')}),
          CborNull(),
          CborList([CborSmallInt(1), CborSmallInt(2), CborSmallInt(3)]),
          CborBytes([1, 2, 3]),
          CborDateTimeInt.fromSecondsSinceEpoch(2),
        ]),
      );
    });
  });

  group('toObject', () {
    test('Test 1', () {
      expect(
        CborValue([
          {'a': 'b'},
          null,
          [1, 2, 3],
          Uint8List.fromList([1, 2, 3]),
          DateTime.fromMillisecondsSinceEpoch(2000),
        ], dateTimeEpoch: true).toObject(),
        [
          {'a': 'b'},
          null,
          [1, 2, 3],
          [1, 2, 3],
          DateTime.fromMillisecondsSinceEpoch(2000).toUtc(),
        ],
      );
    });
  });

  group('Floating point precision', () {
    test('Automatic', () {
      final encoded = cbor.encode(CborFloat(0.0));
      expect(encoded, [0xf9, 0x00, 0x00]);
    });
    test('Half', () {
      final encoded = cbor.encode(CborFloat(0.0)..halfPrecision());
      expect(encoded, [0xf9, 0x00, 0x00]);
    });
    test('Float', () {
      final encoded = cbor.encode(CborFloat(100000.0)..floatPrecision());
      expect(encoded, [0xfa, 0x47, 0xc3, 0x50, 0x00]);
    });
    test('Double', () {
      final encoded = cbor.encode(CborFloat(1.0e+300)..doublePrecision());
      expect(encoded, [0xfb, 0x7e, 0x37, 0xe4, 0x3c, 0x88, 0x00, 0x75, 0x9c]);
    });
    test('Half - value to large', () {
      bool raised = false;
      try {
        cbor.encode(CborFloat(100000.0)..halfPrecision());
      } on ArgumentError {
        raised = true;
      }
      expect(raised, true);
    });
    test('Float - value to large', () {
      bool raised = false;
      try {
        cbor.encode(CborFloat(1.0e+300)..floatPrecision());
      } on ArgumentError {
        raised = true;
      }
      expect(raised, true);
    });
  });
}
