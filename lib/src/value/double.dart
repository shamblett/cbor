/*
 * Package : Cbor
 * Author : S. Hamblett <steve.hamblett@linux.com>
 * Date   : 04/01/2022
 * Copyright :  S.Hamblett
 */

import 'package:cbor/cbor.dart';
import 'package:collection/collection.dart';

import '../constants.dart';
import '../encoder/sink.dart';
import '../utils/float_utils.dart' as float_utils;
import 'internal.dart';

/// Enumeration to allow the user to select which level of precision to
/// use encoding a CBOR float. Defaults to 'automatic'
enum CborFloatPrecision { automatic, half, float, double }

/// A CBOR float.
///
/// Encoded to the least precision which can represent the value losslessly unless
/// the user has selected half, float or double precision.
/// If the user has selected the precision to use and the supplied value cannot
/// be encoded in that precision then an [ArgumentError] is thrown.
abstract class CborFloat extends CborValue {
  CborFloatPrecision precision = CborFloatPrecision.automatic;

  double get value;

  factory CborFloat(double value, {List<int> tags}) = _CborFloatImpl;

  /// Set half precision
  void halfPrecision();

  /// Set float(normal) precision
  void floatPrecision();

  /// Set double precision
  void doublePrecision();
}

class _CborFloatImpl with CborValueMixin implements CborFloat {
  @override
  final double value;

  @override
  final List<int> tags;

  @override
  var precision = CborFloatPrecision.automatic;

  @override
  int get hashCode => Object.hash(value, Object.hashAll(tags));

  _CborFloatImpl(this.value, {this.tags = const []});

  @override
  String toString() => value.toString();

  @override
  bool operator ==(Object other) =>
      other is CborFloat && tags.equals(other.tags) && value == other.value;

  @override
  void encode(EncodeSink sink) {
    sink.addTags(tags);

    if (value.isNaN) {
      // Any bit pattern can be returned from `toFloat16Bytes()` as long as
      // it is NaN, so it's a good idea to make sure this is consistent.
      //
      // This value seems to be ideal as it is the value used in canonical
      // format
      //
      // https://datatracker.ietf.org/doc/html/rfc7049#page-27
      sink.add([0xf9, 0x7e, 0x00]);

      return;
    }

    // Automatic(default) conversion picks the best encoding.
    if (precision == CborFloatPrecision.automatic) {
      if (float_utils.isFloat16Lossless(value)) {
        sink.addHeader(
          CborMajorType.simpleFloat,
          CborAdditionalInfo.halfPrecisionFloat,
        );

        sink.add(float_utils.toFloat16Bytes(value));
      } else if (float_utils.isFloat32Lossless(value)) {
        sink.addHeader(
          CborMajorType.simpleFloat,
          CborAdditionalInfo.singlePrecisionFloat,
        );

        sink.add(float_utils.toFloat32Bytes(value));
      } else {
        sink.addHeader(
          CborMajorType.simpleFloat,
          CborAdditionalInfo.doublePrecisionFloat,
        );

        sink.add(float_utils.toFloat64Bytes(value));
      }
    } else {
      switch (precision) {
        case CborFloatPrecision.half:
          if (float_utils.isFloat16Lossless(value)) {
            sink.addHeader(
              CborMajorType.simpleFloat,
              CborAdditionalInfo.halfPrecisionFloat,
            );
            sink.add(float_utils.toFloat16Bytes(value));
          } else {
            // Invalid conversion
            throw ArgumentError(
              precision,
              'Cannot encode value as a half precision float',
            );
          }
          break;
        case CborFloatPrecision.float:
          if (float_utils.isFloat32Lossless(value)) {
            sink.addHeader(
              CborMajorType.simpleFloat,
              CborAdditionalInfo.singlePrecisionFloat,
            );
            sink.add(float_utils.toFloat32Bytes(value));
          } else {
            // Invalid conversion
            throw ArgumentError(
              precision,
              'Cannot encode value as a normal(32 bit) precision float',
            );
          }
          break;
        case CborFloatPrecision.double:
          if (float_utils.isFloat64Lossless(value)) {
            sink.addHeader(
              CborMajorType.simpleFloat,
              CborAdditionalInfo.doublePrecisionFloat,
            );
            sink.add(float_utils.toFloat64Bytes(value));
          } else {
            // Invalid conversion
            throw ArgumentError(
              precision,
              'Cannot encode value as a double precision float',
            );
          }
          break;
        case CborFloatPrecision.automatic:
        // Nothing to do
      }
    }
  }

  @override
  Object? toObjectInternal(Set<Object> cyclicCheck, ToObjectOptions o) {
    return value;
  }

  @override
  Object? toJsonInternal(Set<Object> cyclicCheck, ToJsonOptions o) {
    return value.isFinite ? value : o.substituteValue;
  }

  /// Select double precision encoding
  @override
  void doublePrecision() => precision = CborFloatPrecision.double;

  /// Select float precision encoding
  @override
  void floatPrecision() => precision = CborFloatPrecision.float;

  /// Select half precision encoding
  @override
  void halfPrecision() => precision = CborFloatPrecision.half;
}

/// A CBOR date time encoded as seconds since epoch in a float.
abstract class CborDateTimeFloat extends CborFloat implements CborDateTime {
  factory CborDateTimeFloat.fromSecondsSinceEpoch(
    double amount, {
    List<int> tags,
  }) = _CborDateTimeFloatImpl.fromSecondsSinceEpoch;

  factory CborDateTimeFloat(DateTime value, {List<int> tags}) =
      _CborDateTimeFloatImpl;
}

class _CborDateTimeFloatImpl extends _CborFloatImpl
    implements CborDateTimeFloat {
  _CborDateTimeFloatImpl.fromSecondsSinceEpoch(
    super.amount, {
    super.tags = const [CborTag.epochDateTime],
  });

  _CborDateTimeFloatImpl(
    DateTime value, {
    super.tags = const [CborTag.epochDateTime],
  }) : super(
         value.microsecond == 0
             ? value.millisecondsSinceEpoch / CborConstants.milliseconds
             : value.microsecondsSinceEpoch / CborConstants.microseconds,
       );

  @override
  Object? toObjectInternal(Set<Object> cyclicCheck, ToObjectOptions o) {
    return o.parseDateTime ? toDateTime() : value;
  }

  @override
  DateTime toDateTime() {
    // At magnitudes of 2^33 seconds a double cannot resolve microseconds.
    if (value.abs() < 8589934592) {
      // Scaling the whole timestamp can round the fraction twice.
      final seconds = value.truncate();
      final micros = ((value - seconds) * CborConstants.microseconds).round();
      return DateTime.fromMicrosecondsSinceEpoch(
        seconds * CborConstants.microseconds + micros,
        isUtc: true,
      );
    }

    return DateTime.fromMillisecondsSinceEpoch(
      (value * 1000).round(),
      isUtc: true,
    );
  }
}
