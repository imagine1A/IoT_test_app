import 'package:flutter/material.dart';
import 'package:iot_llm/services/asr_service.dart';
import 'package:iot_llm/services/asr_settings.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final AsrService _asrService = const AsrService();

  final TextEditingController _apiUrlController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _asrModelController = TextEditingController();
  final TextEditingController _llmModelController = TextEditingController();
  final TextEditingController _pipelineController = TextEditingController();
  final TextEditingController _languageController = TextEditingController();
  final TextEditingController _timeoutController = TextEditingController();

  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    _apiKeyController.dispose();
    _asrModelController.dispose();
    _llmModelController.dispose();
    _pipelineController.dispose();
    _languageController.dispose();
    _timeoutController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final settings = await AsrSettings.load();
    if (!mounted) {
      return;
    }

    setState(() {
      _apiUrlController.text = settings.apiUrl;
      _apiKeyController.text = settings.apiKey;
      _asrModelController.text = settings.asrModel;
      _llmModelController.text = settings.llmModel;
      _pipelineController.text = settings.pipelineMode;
      _languageController.text = settings.language;
      _timeoutController.text = settings.timeoutSec.toString();
    });
  }

  AsrSettings _collectSettingsFromForm() {
    final timeout = int.tryParse(_timeoutController.text.trim()) ?? 120;

    return AsrSettings(
      apiUrl: _apiUrlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
      asrModel: _asrModelController.text.trim(),
      llmModel: _llmModelController.text.trim(),
      pipelineMode: _pipelineController.text.trim(),
      language: _languageController.text.trim(),
      timeoutSec: timeout,
      execute: true,
    );
  }

  Future<void> _saveSettings() async {
    setState(() {
      _isBusy = true;
    });

    try {
      final settings = _collectSettingsFromForm();
      await settings.save();
      if (!mounted) {
        return;
      }
      _showSnackBar('Settings saved.');
    } catch (e) {
      if (!mounted) {
        return;
      }
      _showSnackBar('Save failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isBusy = true;
    });

    try {
      final settings = _collectSettingsFromForm();
      final result = await _asrService.testConnection(settings: settings);
      if (!mounted) {
        return;
      }
      _showSnackBar(result);
    } catch (e) {
      if (!mounted) {
        return;
      }
      _showSnackBar('Connection test failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'ASR Settings',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Configure your Orin AGX endpoint and models.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _LabeledTextField(
                  label: 'Inference Base URL',
                  hint: 'http://192.168.x.x:8765',
                  controller: _apiUrlController,
                ),
                _LabeledTextField(
                  label: 'API Key (optional)',
                  hint: 'Bearer token',
                  controller: _apiKeyController,
                  obscureText: true,
                ),
                _LabeledTextField(
                  label: 'ASR Model (optional metadata)',
                  hint: 'parakeet-0.6b',
                  controller: _asrModelController,
                ),
                _LabeledTextField(
                  label: 'LLM Model (optional metadata)',
                  hint: 'llama-3.2-1b',
                  controller: _llmModelController,
                ),
                _LabeledTextField(
                  label: 'Pipeline Mode',
                  hint: 'asr_llm',
                  controller: _pipelineController,
                ),
                _LabeledTextField(
                  label: 'Language',
                  hint: 'en',
                  controller: _languageController,
                ),
                _LabeledTextField(
                  label: 'Timeout (seconds)',
                  hint: '120',
                  controller: _timeoutController,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isBusy ? null : _testConnection,
                icon: const Icon(Icons.wifi_tethering),
                label: const Text('Test Connection'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _isBusy ? null : _saveSettings,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  const _LabeledTextField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}
