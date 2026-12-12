import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/cairo_quests.dart';
import '../core/errors/app_exception.dart';
import '../models/gamification/gamification_event.dart';
import '../models/quests/quest.dart';
import '../models/quests/quest_progress.dart';
import '../repositories/quest_repository.dart';
import '../services/quest_photo_picker.dart';
import 'auth_controller.dart';

/// Sends a quest's XP to the gamification module (Member 5). In the app this
/// is `GamificationController.trackEvent`; Member 5's `award_xp` RPC ignores
/// a repeat of the same `quest:<id>` reference, so retries never double-award.
typedef QuestRewardSink = Future<void> Function(GamificationEvent event);

/// Emitted once when an explorer finishes a quest. Member 4 (collections) or
/// any other module can listen with [QuestController.addCompletionListener].
class QuestCompletion {
  const QuestCompletion({required this.quest, required this.progress});

  final Quest quest;
  final QuestProgress progress;

  String get locationId => quest.locationId;
  DateTime? get completedAt => progress.completedAt;

  /// Photo storage paths submitted during the quest (pending review).
  List<String> get photoPaths => [
    for (final r in progress.results.values)
      if (r.photoPath != null) r.photoPath!,
  ];
}

/// Result of checking an interactive challenge (spot, match, order, map,
/// find-the-clue or quick choice).
class ChallengeResult {
  const ChallengeResult({
    required this.correct,
    required this.attempts,
    this.fact,
  });

  final bool correct;
  final int attempts;

  /// The verified fact the step unlocks (revealed once correct).
  final String? fact;
}

/// What happened when the explorer moved past a finished step.
class QuestAdvanceResult {
  const QuestAdvanceResult({
    required this.questCompleted,
    required this.xpAwarded,
    this.nextStep,
  });

  final bool questCompleted;

  /// XP recorded by this call (0 when not the final step, already granted,
  /// or the reward could not be recorded yet).
  final int xpAwarded;
  final QuestStep? nextStep;
}

/// Owns the signed-in explorer's quest progress (Member 3).
///
/// Business rules live here, not in widgets:
/// * locked quests cannot be started;
/// * a step only completes once its challenge is validated;
/// * a quest only completes once every step is done;
/// * XP is requested once per quest and recorded idempotently server-side;
/// * repeated taps share one in-flight operation.
class QuestController extends ChangeNotifier {
  QuestController({
    required AuthController auth,
    required QuestRepository repository,
    QuestRewardSink? rewardSink,
    List<Quest>? catalog,
    DateTime Function()? clock,
  }) : _auth = auth,
       _repo = repository,
       _rewardSink = rewardSink,
       _catalog = catalog ?? CairoQuests.all,
       _clock = clock ?? DateTime.now {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthController _auth;
  final QuestRepository _repo;
  final QuestRewardSink? _rewardSink;
  final List<Quest> _catalog;
  final DateTime Function() _clock;

  Map<String, QuestProgress> _progress = const {};
  bool _loading = false;
  AppException? _loadError;
  String? _loadedFor;
  bool _hasLoaded = false;
  Future<void>? _inFlightLoad;
  final Map<String, Future<Object?>> _inFlight = {};
  final Map<String, PickedQuestPhoto> _photoDrafts = {};
  final List<void Function(QuestCompletion)> _completionListeners = [];

  // ------------------------------------------------------------------ reads

  List<Quest> get quests => _catalog;
  bool get isLoading => _loading;
  bool get hasLoaded => _hasLoaded;
  AppException? get loadError => _loadError;

  Quest? questById(String id) {
    for (final q in _catalog) {
      if (q.id == id) return q;
    }
    return null;
  }

  List<Quest> questsForLocation(String locationId) =>
      _catalog.where((q) => q.locationId == locationId).toList();

  QuestProgress? progressFor(String questId) => _progress[questId];

  QuestStatus statusFor(Quest quest) {
    final p = _progress[quest.id];
    if (p != null) {
      return p.isCompleted ? QuestStatus.completed : QuestStatus.inProgress;
    }
    final unlocked = quest.prerequisiteQuestIds.every(
      (id) => _progress[id]?.isCompleted ?? false,
    );
    return unlocked ? QuestStatus.available : QuestStatus.locked;
  }

  /// Titles of the quests that still block [quest].
  List<String> missingPrerequisites(Quest quest) => [
    for (final id in quest.prerequisiteQuestIds)
      if (!(_progress[id]?.isCompleted ?? false)) questById(id)?.title ?? id,
  ];

  /// The step the explorer should play next, or null when finished.
  QuestStep? currentStep(String questId) {
    final quest = questById(questId);
    final p = _progress[questId];
    if (quest == null || p == null || p.isCompleted) return null;
    if (p.currentStepIndex < 0 || p.currentStepIndex >= quest.steps.length) {
      return null;
    }
    return quest.steps[p.currentStepIndex];
  }

  int completedStepCount(String questId) {
    final quest = questById(questId);
    final p = _progress[questId];
    if (quest == null || p == null) return 0;
    return quest.steps.where((s) => p.resultFor(s.id).outcome.isDone).length;
  }

  /// 0..1 progress for cards and bars.
  double completionRatio(Quest quest) {
    if (quest.steps.isEmpty) return 0;
    return completedStepCount(quest.id) / quest.steps.length;
  }

  /// The quest the explorer touched most recently and has not finished.
  Quest? get activeQuest {
    Quest? best;
    DateTime? bestAt;
    for (final q in _catalog) {
      final p = _progress[q.id];
      if (p == null || p.isCompleted) continue;
      if (bestAt == null || p.startedAt.isAfter(bestAt)) {
        best = q;
        bestAt = p.startedAt;
      }
    }
    return best;
  }

  int get completedQuestCount =>
      _progress.values.where((p) => p.isCompleted).length;

  bool isBusy(String key) => _inFlight.containsKey(key);

  /// A photo the explorer picked but has not submitted yet. Kept here, not
  /// in the screen, so it survives leaving and re-opening the challenge.
  PickedQuestPhoto? photoDraft(String questId, String stepId) =>
      _photoDrafts['$questId/$stepId'];

  void setPhotoDraft(String questId, String stepId, PickedQuestPhoto? draft) {
    final key = '$questId/$stepId';
    if (draft == null) {
      if (_photoDrafts.remove(key) == null) return;
    } else {
      _photoDrafts[key] = draft;
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ integration

  /// Called once per quest completion (Member 4 collections, analytics...).
  void addCompletionListener(void Function(QuestCompletion) listener) =>
      _completionListeners.add(listener);

  void removeCompletionListener(void Function(QuestCompletion) listener) =>
      _completionListeners.remove(listener);

  // ------------------------------------------------------------------- load

  void _onAuthChanged() {
    final uid = _auth.isSignedIn ? _auth.userId : null;
    if (uid == null) {
      if (_loadedFor != null || _progress.isNotEmpty) {
        _progress = const {};
        _photoDrafts.clear();
        _loadedFor = null;
        _loadError = null;
        _hasLoaded = false;
        notifyListeners();
      }
      return;
    }
    if (_loadedFor != uid) {
      _loadedFor = uid;
      _progress = const {};
      _photoDrafts.clear();
      _hasLoaded = false;
      unawaited(load());
    }
  }

  Future<void> load() {
    final running = _inFlightLoad;
    if (running != null) return running;
    final f = _load();
    _inFlightLoad = f;
    return f.whenComplete(() {
      if (identical(_inFlightLoad, f)) _inFlightLoad = null;
    });
  }

  Future<void> _load() async {
    final uid = _auth.userId;
    if (uid == null) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final rows = await _repo.fetchProgress(uid);
      if (_auth.userId != uid) return;
      // Rows for quests no longer in the catalog are ignored, not deleted.
      _progress = {
        for (final p in rows)
          if (questById(p.questId) != null) p.questId: p,
      };
      _hasLoaded = true;
    } on AppException catch (e) {
      _loadError = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // -------------------------------------------------------------- mutations

  String _requireUserId() {
    final uid = _auth.userId;
    if (uid == null) throw QuestFailure(QuestFailureKind.unauthenticated);
    return uid;
  }

  Quest _requireQuest(String questId) =>
      questById(questId) ?? (throw QuestFailure(QuestFailureKind.notFound));

  QuestStep _requireStep(Quest quest, String stepId) =>
      quest.stepById(stepId) ?? (throw QuestFailure(QuestFailureKind.notFound));

  QuestProgress _requireProgress(String questId) =>
      _progress[questId] ?? (throw QuestFailure(QuestFailureKind.stepNotReady));

  /// Runs [body] once per [key]; concurrent callers share the same future.
  Future<T> _once<T>(String key, Future<T> Function() body) {
    final running = _inFlight[key];
    if (running != null) return running.then((v) => v as T);
    final f = body();
    _inFlight[key] = f;
    notifyListeners();
    return f.whenComplete(() {
      _inFlight.remove(key);
      notifyListeners();
    });
  }

  Future<void> _save(String uid, QuestProgress p) async {
    final previous = _progress[p.questId];
    _progress = {..._progress, p.questId: p};
    notifyListeners();
    try {
      await _repo.saveProgress(uid, p);
    } catch (_) {
      // Roll back so the screen never shows progress that wasn't saved.
      final next = {..._progress};
      if (previous == null) {
        next.remove(p.questId);
      } else {
        next[p.questId] = previous;
      }
      _progress = next;
      notifyListeners();
      rethrow;
    }
  }

  /// Starts [questId], or returns the saved progress if already started, so
  /// "Continue" always resumes instead of restarting.
  Future<QuestProgress> startQuest(String questId) =>
      _once('start:$questId', () async {
        final uid = _requireUserId();
        final quest = _requireQuest(questId);
        final existing = _progress[questId];
        if (existing != null) return existing;
        if (statusFor(quest) == QuestStatus.locked) {
          throw QuestFailure(QuestFailureKind.questLocked);
        }
        final p = QuestProgress.started(questId, _clock());
        await _save(uid, p);
        return p;
      });

  /// Records that the clue was read, with an optional hint.
  Future<void> markHintUsed(String questId, String stepId) =>
      _once('hint:$questId/$stepId', () async {
        final uid = _requireUserId();
        final quest = _requireQuest(questId);
        _requireStep(quest, stepId);
        final p = _requireProgress(questId);
        final r = p.resultFor(stepId);
        if (r.hintUsed) return;
        await _save(uid, p.withResult(r.copyWith(hintUsed: true)));
      });

  /// Marks the step's clue as read so the challenge opens. Clues are short
  /// scene-setters; there is nothing to type.
  Future<void> solveClue(String questId, String stepId) =>
      _once('clue:$questId/$stepId', () async {
        final uid = _requireUserId();
        final quest = _requireQuest(questId);
        _requireStep(quest, stepId);
        final p = _requireProgress(questId);
        final r = p.resultFor(stepId);
        if (r.clueSolved) return;
        await _save(uid, p.withResult(r.copyWith(clueSolved: true)));
      });

  /// Grades [answer] with the step's own challenge rules. Malformed answers
  /// throw [QuestFailureKind.invalidAnswer] and change nothing. Once a step
  /// is solved, further calls return the saved success unchanged, so
  /// revisiting or double-tapping can never re-grade or re-reward it.
  Future<ChallengeResult> submitChallenge(
    String questId,
    String stepId,
    ChallengeAnswer answer,
  ) => _once('challenge:$questId/$stepId', () async {
    final uid = _requireUserId();
    final quest = _requireQuest(questId);
    final step = _requireStep(quest, stepId);
    final challenge = step.challenge;
    if (challenge is PhotoChallenge) {
      throw QuestFailure(QuestFailureKind.notFound);
    }
    final p = _requireProgress(questId);
    final r = p.resultFor(stepId);
    final fact = quest.factFor(step);
    if (r.outcome == StepOutcome.success) {
      return ChallengeResult(correct: true, attempts: r.attempts, fact: fact);
    }
    if (!challenge.isWellFormed(answer)) {
      throw QuestFailure(QuestFailureKind.invalidAnswer);
    }
    final correct = challenge.check(answer);
    final next = r.copyWith(
      clueSolved: true,
      attempts: r.attempts + 1,
      selectedOptionIndex: answer is ChoiceAnswer ? answer.index : null,
      outcome: correct ? StepOutcome.success : StepOutcome.failed,
      completedAt: correct ? _clock() : null,
    );
    await _save(uid, p.withResult(next));
    return ChallengeResult(
      correct: correct,
      attempts: next.attempts,
      fact: correct ? fact : null,
    );
  });

  /// Quick Choice convenience: validates [selectedIndex] against the
  /// question's explicit correct answer via [submitChallenge].
  Future<ChallengeResult> submitQuizAnswer(
    String questId,
    String stepId,
    int? selectedIndex,
  ) {
    if (selectedIndex == null) {
      return Future.error(QuestFailure(QuestFailureKind.invalidAnswer));
    }
    return submitChallenge(questId, stepId, ChoiceAnswer(selectedIndex));
  }

  /// Uploads a photo for review. The step becomes `pendingReview`, which
  /// lets the quest continue but is never shown as "verified". A step that
  /// already has a submission returns it unchanged. [note] is an optional
  /// field note the explorer wrote (validated by the screen's form).
  Future<StepResult> submitPhoto(
    String questId,
    String stepId,
    Uint8List bytes, {
    String? note,
  }) => _once('photo:$questId/$stepId', () async {
    final uid = _requireUserId();
    final quest = _requireQuest(questId);
    final step = _requireStep(quest, stepId);
    if (step.challenge is! PhotoChallenge) {
      throw QuestFailure(QuestFailureKind.notFound);
    }
    final p = _requireProgress(questId);
    final r = p.resultFor(stepId);
    if (r.outcome.isDone) return r;
    final path = await _repo.submitPhoto(
      uid,
      questId: questId,
      stepId: stepId,
      bytes: bytes,
    );
    final next = r.copyWith(
      clueSolved: true,
      attempts: r.attempts + 1,
      outcome: StepOutcome.pendingReview,
      photoPath: path,
      note: (note?.trim().isEmpty ?? true) ? null : note!.trim(),
      completedAt: _clock(),
    );
    await _save(uid, p.withResult(next));
    _photoDrafts.remove('$questId/$stepId');
    return next;
  });

  /// Moves past the current step once its challenge is done. On the final
  /// step the quest is completed and its XP is requested exactly once.
  Future<QuestAdvanceResult> advance(String questId) =>
      _once('advance:$questId', () async {
        final uid = _requireUserId();
        final quest = _requireQuest(questId);
        var p = _requireProgress(questId);
        if (p.isCompleted) {
          return const QuestAdvanceResult(questCompleted: true, xpAwarded: 0);
        }
        final step = currentStep(questId);
        if (step == null || !p.resultFor(step.id).outcome.isDone) {
          throw QuestFailure(QuestFailureKind.stepNotReady);
        }
        final nextIndex = p.currentStepIndex + 1;
        if (nextIndex < quest.steps.length) {
          p = p.copyWith(currentStepIndex: nextIndex);
          await _save(uid, p);
          return QuestAdvanceResult(
            questCompleted: false,
            xpAwarded: 0,
            nextStep: quest.steps[nextIndex],
          );
        }
        final allDone = quest.steps.every(
          (s) => p.resultFor(s.id).outcome.isDone,
        );
        if (!allDone) throw QuestFailure(QuestFailureKind.stepNotReady);

        p = p.copyWith(
          isCompleted: true,
          currentStepIndex: quest.steps.length,
          completedAt: _clock(),
        );
        await _save(uid, p);
        final xp = await _grantReward(uid, quest);
        final saved = _progress[questId]!;
        for (final l in List.of(_completionListeners)) {
          l(QuestCompletion(quest: quest, progress: saved));
        }
        return QuestAdvanceResult(questCompleted: true, xpAwarded: xp);
      });

  /// Retries recording XP for a completed quest whose reward didn't go
  /// through (e.g. offline at the moment of completion).
  Future<int> retryReward(String questId) => _once('reward:$questId', () async {
    final uid = _requireUserId();
    final quest = _requireQuest(questId);
    final p = _progress[questId];
    if (p == null || !p.isCompleted || p.xpGranted) return 0;
    return _grantReward(uid, quest);
  });

  /// Returns the XP recorded, or 0 if there's no sink or it failed (the
  /// quest stays completed with `xpGranted == false`, so it can be retried).
  Future<int> _grantReward(String uid, Quest quest) async {
    final sink = _rewardSink;
    final p = _progress[quest.id];
    if (sink == null || p == null || p.xpGranted) return 0;
    try {
      await sink(
        GamificationEvent.questCompleted(
          questId: quest.id,
          questTitle: quest.title,
          xpAmount: quest.xpReward,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[quests] reward not recorded: $e');
      return 0;
    }
    await _save(uid, p.copyWith(xpGranted: true));
    return quest.xpReward;
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _completionListeners.clear();
    super.dispose();
  }
}
