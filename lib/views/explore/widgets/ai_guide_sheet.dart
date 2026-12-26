import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../models/location.dart';
import '../../../services/ai_guide_service.dart';

/// Opens the "Ask the AI Guide" bottom sheet for [location].
Future<void> showAiGuideSheet(BuildContext context, Location location) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true, // lets the sheet move up with the keyboard
    backgroundColor: HcColors.plum,
    builder: (_) => AiGuideSheet(location: location),
  );
}

/// Ask a question about a landmark, then read the answer aloud.
class AiGuideSheet extends StatefulWidget {
  const AiGuideSheet({super.key, required this.location});

  final Location location;

  @override
  State<AiGuideSheet> createState() => _AiGuideSheetState();
}

class _AiGuideSheetState extends State<AiGuideSheet> {
  final AiGuideService _ai = AiGuideService();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _question = TextEditingController();

  // Small pieces of state, each rebuilt by a ValueListenableBuilder.
  final ValueNotifier<bool> _loading = ValueNotifier(false);
  final ValueNotifier<String?> _answer = ValueNotifier(null);
  final ValueNotifier<bool> _speaking = ValueNotifier(false);
  final ValueNotifier<String?> _error = ValueNotifier(null);

  @override
  void initState() {
    super.initState();
    _question.text = 'What is the story behind this place?';
    _tts.setCompletionHandler(() => _speaking.value = false);
    _tts.setCancelHandler(() => _speaking.value = false);
  }

  @override
  void dispose() {
    _tts.stop();
    _question.dispose();
    _loading.dispose();
    _answer.dispose();
    _speaking.dispose();
    _error.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final question = _question.text.trim();
    if (question.isEmpty) return;
    FocusScope.of(context).unfocus();
    await _tts.stop();
    _speaking.value = false;
    _loading.value = true;
    _error.value = null;
    try {
      _answer.value = await _ai.ask(
        landmarkName: widget.location.name,
        question: question,
      );
    } catch (e) {
      debugPrint('AiGuideSheet: $e');
      _answer.value = null;
      _error.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _loading.value = false;
    }
  }

  Future<void> _toggleSpeak(String text) async {
    if (_speaking.value) {
      await _tts.stop();
      _speaking.value = false;
    } else {
      _speaking.value = true;
      await _tts.speak(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Height of the on-screen keyboard, so the sheet stays above it.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        HcSpace.lg,
        HcSpace.lg,
        HcSpace.lg,
        HcSpace.lg + keyboard,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('ASK THE AI GUIDE', style: HcText.eyebrow),
            const SizedBox(height: HcSpace.xs),
            Text(widget.location.name, style: HcText.headline),
            const SizedBox(height: HcSpace.md),
            if (!AiGuideService.isConfigured)
              Padding(
                padding: const EdgeInsets.only(bottom: HcSpace.md),
                child: Text(
                  'The AI guide is off. Add OPENAI_API_KEY to .env and run '
                  'again with --dart-define-from-file=.env.',
                  style: HcText.caption,
                ),
              ),
            TextField(
              controller: _question,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
              decoration: const InputDecoration(labelText: 'Your question'),
            ),
            const SizedBox(height: HcSpace.md),
            ValueListenableBuilder<bool>(
              valueListenable: _loading,
              builder:
                  (context, loading, _) => HcButton(
                    label: 'Ask',
                    icon: Icons.auto_awesome,
                    loading: loading,
                    onPressed: AiGuideService.isConfigured ? _ask : null,
                  ),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: _error,
              builder: (context, error, _) {
                if (error == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: HcSpace.md),
                  child: Text(
                    error,
                    style: HcText.caption.copyWith(color: HcColors.error),
                  ),
                );
              },
            ),
            ValueListenableBuilder<String?>(
              valueListenable: _answer,
              builder: (context, answer, _) {
                if (answer == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: HcSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(answer, style: HcText.body),
                      const SizedBox(height: HcSpace.sm),
                      ValueListenableBuilder<bool>(
                        valueListenable: _speaking,
                        builder:
                            (context, speaking, _) => TextButton.icon(
                              onPressed: () => _toggleSpeak(answer),
                              icon: Icon(
                                speaking
                                    ? Icons.stop_circle_outlined
                                    : Icons.volume_up_outlined,
                              ),
                              label: Text(speaking ? 'Stop' : 'Listen'),
                            ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
