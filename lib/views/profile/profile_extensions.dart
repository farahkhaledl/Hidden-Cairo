import 'package:flutter/widgets.dart';

import '../../models/user_profile.dart';

typedef ProfileSectionBuilder =
    Widget Function(BuildContext context, UserProfile profile);

enum ProfileSlot {
  /// Directly under the name, e.g. Member 5's level + XP bar.
  header,

  /// Stat tiles row, e.g. places / badges / quests (Members 3–5).
  stats,

  /// Full-width sections below account info, e.g. Member 4's
  /// "My Collections" preview.
  sections,
}

class _Entry {
  const _Entry(this.id, this.order, this.builder);
  final String id;
  final int order;
  final ProfileSectionBuilder builder;
}

/// Integration point that lets other members show their data on the
/// Profile screen without editing Member 1's code.
///
/// ```dart
/// // in Member 5's module init:
/// ProfileExtensions.register(
///   ProfileSlot.header,
///   id: 'gamification.level',
///   builder: (context, profile) => LevelProgressBar(userId: profile.id),
/// );
/// ```
/// Nothing is rendered for a slot until a module registers a builder, so the
/// profile never shows fake XP, badges or collections.
abstract final class ProfileExtensions {
  static final Map<ProfileSlot, List<_Entry>> _slots = {
    for (final s in ProfileSlot.values) s: <_Entry>[],
  };

  static void register(
    ProfileSlot slot, {
    required String id,
    required ProfileSectionBuilder builder,
    int order = 100,
  }) {
    final list = _slots[slot]!..removeWhere((e) => e.id == id);
    list
      ..add(_Entry(id, order, builder))
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  static void unregister(String id) {
    for (final l in _slots.values) {
      l.removeWhere((e) => e.id == id);
    }
  }

  static bool has(ProfileSlot slot) => _slots[slot]!.isNotEmpty;

  static List<Widget> build(
    ProfileSlot slot,
    BuildContext context,
    UserProfile p,
  ) => [
    for (final e in _slots[slot]!)
      KeyedSubtree(key: ValueKey(e.id), child: e.builder(context, p)),
  ];

  @visibleForTesting
  static void reset() {
    for (final l in _slots.values) {
      l.clear();
    }
  }
}
