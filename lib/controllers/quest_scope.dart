import 'package:flutter/widgets.dart';

import '../services/quest_photo_picker.dart';
import 'quest_controller.dart';

/// Makes Member 3's [QuestController] (and the photo picker) available to
/// the widget tree, rebuilding listeners when quest progress changes.
///
/// ```dart
/// final quests = context.quests;              // listens
/// await QuestScope.read(context).startQuest(id); // in callbacks
/// ```
class QuestScope extends InheritedNotifier<QuestController> {
  const QuestScope({
    super.key,
    required QuestController controller,
    required this.photoPicker,
    required super.child,
  }) : super(notifier: controller);

  final QuestPhotoPicker photoPicker;

  QuestController get controller => notifier!;

  static QuestScope? _maybe(BuildContext context, {required bool listen}) =>
      listen
          ? context.dependOnInheritedWidgetOfExactType<QuestScope>()
          : context.getInheritedWidgetOfExactType<QuestScope>();

  /// Listening lookup for `build` methods.
  static QuestController of(BuildContext context) {
    final scope = _maybe(context, listen: true);
    assert(
      scope != null,
      'QuestScope not found. Wrap the app in QuestScope (see app.dart).',
    );
    return scope!.controller;
  }

  /// Non-listening lookup for callbacks such as `onPressed`.
  static QuestController read(BuildContext context) {
    final scope = _maybe(context, listen: false);
    assert(
      scope != null,
      'QuestScope not found. Wrap the app in QuestScope (see app.dart).',
    );
    return scope!.controller;
  }

  /// Whether the quest module is mounted (non-listening).
  static bool isMounted(BuildContext context) =>
      _maybe(context, listen: false) != null;

  /// Null in tests or modules mounted without the quest module.
  static QuestController? maybeOf(BuildContext context) =>
      _maybe(context, listen: true)?.controller;

  static QuestPhotoPicker pickerOf(BuildContext context) {
    final scope = _maybe(context, listen: false);
    assert(
      scope != null,
      'QuestScope not found. Wrap the app in QuestScope (see app.dart).',
    );
    return scope!.photoPicker;
  }
}

extension QuestScopeContext on BuildContext {
  /// The signed-in explorer's quest state (listens for changes).
  QuestController get quests => QuestScope.of(this);
}
