/// Turns noisy RSSI readings into a stable "very close" decision.
/// RSSI is NOT distance: calibrate [thresholdDbm] per phone model.
class ProximityDetector {
  ProximityDetector({
    this.thresholdDbm = -55,
    this.window = const Duration(seconds: 1),
    this.dwell = const Duration(seconds: 1),
    this.staleAfter = const Duration(seconds: 3),
  });

  final int thresholdDbm;

  /// Samples older than this (relative to the newest) are dropped.
  final Duration window;

  /// The median must stay at/above the threshold this long before "close".
  final Duration dwell;

  /// A peer not heard from for this long is no longer close.
  final Duration staleAfter;

  final Map<String, List<_Sample>> _samples = {};
  final Map<String, DateTime> _closeSince = {};
  final Map<String, DateTime> _lastSeen = {};

  void add(String peerId, int rssi, DateTime at) {
    final list = _samples.putIfAbsent(peerId, () => []);
    list.add(_Sample(rssi, at));
    list.removeWhere((s) => at.difference(s.at) > window);
    _lastSeen[peerId] = at;

    final m = median(peerId);
    if (list.length >= 2 && m != null && m >= thresholdDbm) {
      _closeSince.putIfAbsent(peerId, () => at);
    } else {
      _closeSince.remove(peerId);
    }
  }

  double? median(String peerId) {
    final list = _samples[peerId];
    if (list == null || list.isEmpty) return null;
    final v = list.map((s) => s.rssi).toList()..sort();
    final mid = v.length ~/ 2;
    return v.length.isOdd ? v[mid].toDouble() : (v[mid - 1] + v[mid]) / 2;
  }

  bool isClose(String peerId, DateTime now) {
    final since = _closeSince[peerId];
    final seen = _lastSeen[peerId];
    if (since == null || seen == null) return false;
    if (now.difference(seen) > staleAfter) return false;
    return now.difference(since) >= dwell;
  }

  List<String> closePeers(DateTime now) =>
      _samples.keys.where((id) => isClose(id, now)).toList();

  void reset() {
    _samples.clear();
    _closeSince.clear();
    _lastSeen.clear();
  }
}

class _Sample {
  const _Sample(this.rssi, this.at);
  final int rssi;
  final DateTime at;
}
