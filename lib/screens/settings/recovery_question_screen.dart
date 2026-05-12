import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/crypto_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

class RecoveryQuestionScreen extends StatefulWidget {
  const RecoveryQuestionScreen({super.key});

  @override
  State<RecoveryQuestionScreen> createState() => _RecoveryQuestionScreenState();
}

class _RecoveryQuestionScreenState extends State<RecoveryQuestionScreen> {
  // English keys stored in settings — mapped to localized text via _localizedQuestions
  static const _questionKeys = [
    "Where's my birthplace?",
    "What is my pet's name?",
    "What is my mother's maiden name?",
    "What was my first school?",
    "What is my favorite movie?",
    "What city was I born in?",
  ];

  List<String> _localizedQuestions(AppLocalizations l) => [
    l.whereIsBirthplace,
    l.whatIsPetName,
    l.whatIsMotherMaidenName,
    l.whatWasFirstSchool,
    l.whatIsFavoriteMovie,
    l.whatCityBornIn,
  ];

  late String _selectedQuestion;
  late final TextEditingController _answerController;

  @override
  void initState() {
    super.initState();
    _selectedQuestion = SettingsService.getString('recoveryQuestion');
    if (!_questionKeys.contains(_selectedQuestion)) {
      _selectedQuestion = _questionKeys.first;
    }
    // The answer is no longer stored anywhere, so it can't be pre-filled.
    _answerController = TextEditingController();
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  String _displayQuestion(AppLocalizations l, String key) {
    final idx = _questionKeys.indexOf(key);
    if (idx >= 0) return _localizedQuestions(l)[idx];
    return key;
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    final answer = _answerController.text.trim();
    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.pleaseEnterRecoveryAnswer)),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      // Re-wraps the master key under the new answer; needs the vault
      // unlocked (throws VaultLockedException otherwise).
      await CryptoService.setRecoveryAnswer(answer);
      await SettingsService.set('recoveryQuestion', _selectedQuestion);
    } catch (e) {
      debugPrint('RecoveryQuestionScreen: save failed: $e');
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.currentPinIncorrect)),
        );
      }
      return;
    }
    if (mounted) {
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.recoveryQuestionSaved)),
      );
      Navigator.pop(context);
    }
  }

  void _showQuestionPicker() {
    final l = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Material(
        color: AppTheme.surfaceContainerHigh,
        child: ListView(
          shrinkWrap: true,
          children: _questionKeys.map((key) {
            return ListTile(
              title: Text(_displayQuestion(l, key),
                  style: AppTheme.appFont(
                      color: AppTheme.onSurface, fontSize: 14)),
              trailing: _selectedQuestion == key
                  ? Icon(Icons.check, color: AppTheme.primary, size: 20)
                  : null,
              onTap: () {
                setState(() => _selectedQuestion = key);
                Navigator.pop(ctx);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l.passwordRecoveryQuestionTitle,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question selector
            Text(l.question,
                style: AppTheme.appFont(
                    color: AppTheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _showQuestionPicker,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _displayQuestion(l, _selectedQuestion),
                        style: AppTheme.appFont(
                            color: AppTheme.onSurface, fontSize: 14),
                      ),
                    ),
                    Icon(Icons.arrow_drop_down,
                        color: AppTheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Answer field
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(l.answer,
                    style: AppTheme.appFont(
                        color: AppTheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                Expanded(
                  child: TextField(
                    controller: _answerController,
                    style: AppTheme.appFont(
                        color: AppTheme.onSurface, fontSize: 14),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.only(bottom: 6),
                      border: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.primary),
                      ),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.primary),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.primary, width: 2),
                      ),
                      filled: false,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Explanation
            Text(
              l.recoveryQuestionDesc,
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // OK button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(l.ok,
                    style: AppTheme.appFont(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
