import '../../../core/utils/formatters.dart';
import '../domain/personal_records.dart';

String formatRecordValue(RecordKind kind, num value) => switch (kind) {
  RecordKind.bodyweightReps => '${value.round()} reps',
  RecordKind.addedLoad => '+${formatNumber(value)} kg',
  RecordKind.duration => formatSeconds(value.round()),
};
