import 'package:flutter/widgets.dart';

import '../services/quest_photo_picker.dart';
import 'collection_controller.dart';

/// Makes Member 4's [CollectionController] (and the photo picker used for
/// photo memories) available to the widget tree, rebuilding listeners when
/// the collection changes.
///
/// ```dart
/// final collection = context.collection;                 // listens
/// await CollectionScope.read(context).toggleSaved(id);   // in callbacks
/// ```
class CollectionScope extends InheritedNotifier<CollectionController> {
  const CollectionScope({
    super.key,
    required CollectionController controller,
    required this.photoPicker,
    required super.child,
  }) : super(notifier: controller);

  /// Same camera/gallery picker Member 3 uses for quest photos.
  final QuestPhotoPicker photoPicker;

  CollectionController get controller => notifier!;

  static CollectionScope? _maybe(
    BuildContext context, {
    required bool listen,
  }) =>
      listen
          ? context.dependOnInheritedWidgetOfExactType<CollectionScope>()
          : context.getInheritedWidgetOfExactType<CollectionScope>();

  /// Listening lookup for `build` methods.
  static CollectionController of(BuildContext context) {
    final scope = _maybe(context, listen: true);
    assert(
      scope != null,
      'CollectionScope not found. Wrap the app in CollectionScope (see app.dart).',
    );
    return scope!.controller;
  }

  /// Non-listening lookup for callbacks such as `onPressed`.
  static CollectionController read(BuildContext context) {
    final scope = _maybe(context, listen: false);
    assert(
      scope != null,
      'CollectionScope not found. Wrap the app in CollectionScope (see app.dart).',
    );
    return scope!.controller;
  }

  /// Whether the collection module is mounted (non-listening).
  static bool isMounted(BuildContext context) =>
      _maybe(context, listen: false) != null;

  /// Null in tests or modules mounted without the collection module.
  static CollectionController? maybeOf(BuildContext context) =>
      _maybe(context, listen: true)?.controller;

  static QuestPhotoPicker pickerOf(BuildContext context) {
    final scope = _maybe(context, listen: false);
    assert(
      scope != null,
      'CollectionScope not found. Wrap the app in CollectionScope (see app.dart).',
    );
    return scope!.photoPicker;
  }
}

extension CollectionScopeContext on BuildContext {
  /// The signed-in explorer's collection (listens for changes).
  CollectionController get collection => CollectionScope.of(this);
}
