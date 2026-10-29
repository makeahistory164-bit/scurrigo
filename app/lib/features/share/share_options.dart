import 'package:flutter/foundation.dart';

enum ShareBackground { photo, standard }

enum ShareLayout { route, metrics }

@immutable
class ShareOptions {
  const ShareOptions({
    required this.background,
    required this.layout,
    required this.showDistance,
    required this.showDuration,
    required this.showPace,
    required this.showDate,
    required this.showName,
    required this.showBadge,
    required this.privacyShare,
  });

  factory ShareOptions.initial({required bool hasEarnedBadges}) {
    return ShareOptions(
      background: ShareBackground.standard,
      layout: ShareLayout.metrics,
      showDistance: true,
      showDuration: true,
      showPace: true,
      showDate: true,
      showName: true,
      showBadge: hasEarnedBadges,
      privacyShare: true,
    );
  }

  final ShareBackground background;
  final ShareLayout layout;
  final bool showDistance;
  final bool showDuration;
  final bool showPace;
  final bool showDate;
  final bool showName;
  final bool showBadge;
  final bool privacyShare;

  ShareOptions copyWith({
    ShareBackground? background,
    ShareLayout? layout,
    bool? showDistance,
    bool? showDuration,
    bool? showPace,
    bool? showDate,
    bool? showName,
    bool? showBadge,
    bool? privacyShare,
  }) {
    return ShareOptions(
      background: background ?? this.background,
      layout: layout ?? this.layout,
      showDistance: showDistance ?? this.showDistance,
      showDuration: showDuration ?? this.showDuration,
      showPace: showPace ?? this.showPace,
      showDate: showDate ?? this.showDate,
      showName: showName ?? this.showName,
      showBadge: showBadge ?? this.showBadge,
      privacyShare: privacyShare ?? this.privacyShare,
    );
  }
}
