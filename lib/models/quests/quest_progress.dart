/// Outcome of a single quest step's challenge.
enum StepOutcome {
  notStarted('not_started'),

  /// Challenge solved (spot, match, order, map, pick or quick choice).
  success('success'),

  /// Latest answer was wrong; the explorer can retry (no penalty).
  failed('failed'),

  /// Photo submitted and stored, waiting for a human review.
  pendingReview('pending_review');

  const StepOutcome(this.dbValue);
  final String dbValue;

  /// Step counts as done for quest progression.
  bool get isDone => this == success || this == pendingReview;

  static StepOutcome fromDb(Object? v) => StepOutcome.values.firstWhere(
    (o) => o.dbValue == v,
    orElse: () => StepOutcome.notStarted,
  );
}

/// The explorer's saved result for one step.
class StepResult {
  const StepResult({
    required this.stepId,
    this.clueSolved = false,
    this.hintUsed = false,
    this.outcome = StepOutcome.notStarted,
    this.attempts = 0,
    this.selectedOptionIndex,
    this.photoPath,
    this.note,
    this.completedAt,
  });

  final String stepId;
  final bool clueSolved;
  final bool hintUsed;
  final StepOutcome outcome;

  /// Answers submitted so far.
  final int attempts;
  final int? selectedOptionIndex;

  /// Storage path of the submitted photo.
  final String? photoPath;

  /// Optional field note written with a photo submission.
  final String? note;
  final DateTime? completedAt;

  StepResult copyWith({
    bool? clueSolved,
    bool? hintUsed,
    StepOutcome? outcome,
    int? attempts,
    int? selectedOptionIndex,
    String? photoPath,
    String? note,
    DateTime? completedAt,
  }) => StepResult(
    stepId: stepId,
    clueSolved: clueSolved ?? this.clueSolved,
    hintUsed: hintUsed ?? this.hintUsed,
    outcome: outcome ?? this.outcome,
    attempts: attempts ?? this.attempts,
    selectedOptionIndex: selectedOptionIndex ?? this.selectedOptionIndex,
    photoPath: photoPath ?? this.photoPath,
    note: note ?? this.note,
    completedAt: completedAt ?? this.completedAt,
  );

  Map<String, dynamic> toMap() => {
    'clue_solved': clueSolved,
    'hint_used': hintUsed,
    'outcome': outcome.dbValue,
    'attempts': attempts,
    if (selectedOptionIndex != null) 'selected': selectedOptionIndex,
    if (photoPath != null) 'photo_path': photoPath,
    if (note != null) 'note': note,
    if (completedAt != null)
      'completed_at': completedAt!.toUtc().toIso8601String(),
  };

  factory StepResult.fromMap(String stepId, Map<String, dynamic> m) =>
      StepResult(
        stepId: stepId,
        clueSolved: m['clue_solved'] == true,
        hintUsed: m['hint_used'] == true,
        outcome: StepOutcome.fromDb(m['outcome']),
        attempts: (m['attempts'] as num?)?.toInt() ?? 0,
        selectedOptionIndex: (m['selected'] as num?)?.toInt(),
        photoPath: m['photo_path'] as String?,
        note: m['note'] as String?,
        completedAt:
            DateTime.tryParse(m['completed_at'] as String? ?? '')?.toLocal(),
      );
}

/// Saved progress of one quest for one explorer (`public.quest_progress`).
class QuestProgress {
  const QuestProgress({
    required this.questId,
    required this.isCompleted,
    required this.currentStepIndex,
    required this.results,
    required this.xpGranted,
    required this.startedAt,
    this.completedAt,
  });

  factory QuestProgress.started(String questId, DateTime now) => QuestProgress(
    questId: questId,
    isCompleted: false,
    currentStepIndex: 0,
    results: const {},
    xpGranted: false,
    startedAt: now,
  );

  final String questId;
  final bool isCompleted;

  /// Index of the step the explorer is on (equals the step count once done).
  final int currentStepIndex;
  final Map<String, StepResult> results;

  /// True once the quest's XP was recorded by the gamification module.
  final bool xpGranted;
  final DateTime startedAt;
  final DateTime? completedAt;

  StepResult resultFor(String stepId) =>
      results[stepId] ?? StepResult(stepId: stepId);

  QuestProgress copyWith({
    bool? isCompleted,
    int? currentStepIndex,
    Map<String, StepResult>? results,
    bool? xpGranted,
    DateTime? completedAt,
  }) => QuestProgress(
    questId: questId,
    isCompleted: isCompleted ?? this.isCompleted,
    currentStepIndex: currentStepIndex ?? this.currentStepIndex,
    results: results ?? this.results,
    xpGranted: xpGranted ?? this.xpGranted,
    startedAt: startedAt,
    completedAt: completedAt ?? this.completedAt,
  );

  QuestProgress withResult(StepResult r) =>
      copyWith(results: {...results, r.stepId: r});

  /// Row for `public.quest_progress` (user_id is added by the repository).
  Map<String, dynamic> toRow() => {
    'quest_id': questId,
    'status': isCompleted ? 'completed' : 'in_progress',
    'current_step': currentStepIndex,
    'step_results': {for (final e in results.entries) e.key: e.value.toMap()},
    'xp_granted': xpGranted,
    'started_at': startedAt.toUtc().toIso8601String(),
    'completed_at': completedAt?.toUtc().toIso8601String(),
  };

  factory QuestProgress.fromRow(Map<String, dynamic> row) {
    final raw = row['step_results'];
    final results = <String, StepResult>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (k is String && v is Map) {
          results[k] = StepResult.fromMap(k, Map<String, dynamic>.from(v));
        }
      });
    }
    return QuestProgress(
      questId: row['quest_id'] as String,
      isCompleted: row['status'] == 'completed',
      currentStepIndex: (row['current_step'] as num?)?.toInt() ?? 0,
      results: results,
      xpGranted: row['xp_granted'] == true,
      startedAt:
          DateTime.tryParse(row['started_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      completedAt:
          DateTime.tryParse(row['completed_at'] as String? ?? '')?.toLocal(),
    );
  }
}
