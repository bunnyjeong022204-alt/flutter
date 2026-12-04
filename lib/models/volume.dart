import 'dart:math' as math;

import 'story.dart';

/// 설정의 '한 권 완성 기준'. 고정된 일수가 아니라 기기 현지 날짜의 달력으로 센다.
enum VolumePeriod {
  days15('15d', '15일'),
  days30('30d', '30일'),
  months2('2m', '2개월'),
  months6('6m', '6개월'),
  year1('1y', '1년'),
  years2('2y', '2년');

  const VolumePeriod(this.key, this.label);

  /// 저장할 때 쓰는 이름.
  final String key;
  final String label;

  /// 첫 권의 기준(사용자 결정, 2026-12-04).
  static const first = days30;

  static VolumePeriod? fromKey(Object? key) {
    for (final period in values) {
      if (period.key == key) return period;
    }
    return null;
  }

  /// [start] 날짜부터 이 기간이 지난 날. 이 날이 되면 그 권이 완성된다.
  /// 달·해 단위는 같은 날짜로 넘기되, 그 달에 없는 날(31일, 2월 29일)은 그 달의 마지막 날로 한다.
  DateTime endFrom(DateTime start) {
    final day = dateOnly(start);
    return switch (this) {
      days15 => DateTime(day.year, day.month, day.day + 15),
      days30 => DateTime(day.year, day.month, day.day + 30),
      months2 => addMonths(day, 2),
      months6 => addMonths(day, 6),
      year1 => addMonths(day, 12),
      years2 => addMonths(day, 24),
    };
  }

  static DateTime addMonths(DateTime day, int months) {
    final index = day.month - 1 + months;
    final year = day.year + index ~/ 12;
    final month = index % 12 + 1;
    final last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, math.min(day.day, last));
  }
}

/// 시간을 뺀 그 날의 현지 자정.
DateTime dateOnly(DateTime at) => DateTime(at.year, at.month, at.day);

/// 달력 날짜 사이의 날 수. 서머타임으로 하루가 23·25시간이어도 날짜로만 센다.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// 다이어리 한 권. [start] 부터 [end] 전날까지가 이 권의 기간이다.
class DiaryVolume {
  DiaryVolume({
    required this.number,
    required DateTime start,
    required this.period,
  }) : start = dateOnly(start);

  final int number;
  final DateTime start;

  /// 이 권을 시작할 때 정해진 기준. 설정을 바꿔도 이 권에는 그대로다.
  final VolumePeriod period;

  /// 완성되는 날(이 날은 이 권에 들지 않는다).
  DateTime get end => period.endFrom(start);

  /// 이 권의 날 수. 날마다 정원문에 장식 자리가 하나씩 있다.
  int get days => daysBetween(start, end);

  bool contains(DateTime date) {
    final day = dateOnly(date);
    return !day.isBefore(start) && day.isBefore(end);
  }

  /// 기기 날짜로 [today] 가 완성일이거나 그 뒤면 완성.
  bool isCompleteOn(DateTime today) => !dateOnly(today).isBefore(end);

  /// 이 날짜가 이 권의 몇 번째 날인지(0부터).
  int dayIndex(DateTime date) => daysBetween(start, date);

  Map<String, Object?> toJson() => {
    'number': number,
    'start': dateKey(start),
    'period': period.key,
  };

  static DiaryVolume? fromJson(Object? json) {
    if (json is! Map) return null;
    final number = json['number'];
    final start = DateTime.tryParse('${json['start']}');
    final period = VolumePeriod.fromKey(json['period']);
    if (number is! int || start == null || period == null) return null;
    return DiaryVolume(number: number, start: start, period: period);
  }
}
