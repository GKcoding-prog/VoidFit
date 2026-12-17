/// Tape-measure sites tracked in the Progress tab.
enum MeasurementSite {
  chest('Chest'),
  shoulders('Shoulders'),
  waist('Waist'),
  neck('Neck'),
  leftArm('Left arm'),
  rightArm('Right arm'),
  leftForearm('Left forearm'),
  rightForearm('Right forearm'),
  leftThigh('Left thigh'),
  rightThigh('Right thigh');

  const MeasurementSite(this.label);
  final String label;
}

/// One measuring session; sites not measured are absent.
class MeasurementEntry {
  const MeasurementEntry(this.id, this.recordedAt, this.values, this.notes);

  final int id;
  final DateTime recordedAt;
  final Map<MeasurementSite, double> values;
  final String notes;
}

/// Change of [site] between the two most recent entries that measured it
/// (entries must be oldest first). Null if fewer than two readings exist.
double? latestChange(List<MeasurementEntry> entries, MeasurementSite site) {
  final readings = [
    for (final e in entries)
      if (e.values[site] != null) e.values[site]!,
  ];
  if (readings.length < 2) return null;
  return readings.last - readings[readings.length - 2];
}

/// Most recent reading of [site], or null.
double? latestValue(List<MeasurementEntry> entries, MeasurementSite site) {
  for (final e in entries.reversed) {
    final v = e.values[site];
    if (v != null) return v;
  }
  return null;
}
