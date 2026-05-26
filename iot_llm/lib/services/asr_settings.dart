import 'package:shared_preferences/shared_preferences.dart';

class AsrSettings {
  const AsrSettings({
    required this.apiUrl,
    required this.apiKey,
    required this.asrModel,
    required this.llmModel,
    required this.pipelineMode,
    required this.language,
    required this.timeoutSec,
    required this.execute,
  });

  static const String _apiUrlDefine = String.fromEnvironment('ASR_API_URL');
  static const String _apiKeyDefine = String.fromEnvironment('ASR_API_KEY');
  static const String _asrModelDefine = String.fromEnvironment(
    'ASR_MODEL',
    defaultValue: 'parakeet-0.6b',
  );
  static const String _llmModelDefine = String.fromEnvironment(
    'LLM_MODEL',
    defaultValue: 'llama-3.2-1b',
  );
  static const String _pipelineModeDefine = String.fromEnvironment(
    'PIPELINE_MODE',
    defaultValue: 'asr_llm',
  );
  static const String _languageDefine = String.fromEnvironment(
    'ASR_LANGUAGE',
    defaultValue: 'en',
  );
  static const int _timeoutSecDefine = int.fromEnvironment(
    'ASR_TIMEOUT_SEC',
    defaultValue: 120,
  );
  static const bool _executeDefine = bool.fromEnvironment(
    'EXECUTE_COMMAND',
    defaultValue: true,
  );

  static const String _apiUrlKey = 'asr.apiUrl';
  static const String _apiKeyKey = 'asr.apiKey';
  static const String _asrModelKey = 'asr.asrModel';
  static const String _llmModelKey = 'asr.llmModel';
  static const String _pipelineModeKey = 'asr.pipelineMode';
  static const String _languageKey = 'asr.language';
  static const String _timeoutSecKey = 'asr.timeoutSec';
  static const String _executeKey = 'asr.execute';

  final String apiUrl;
  final String apiKey;
  final String asrModel;
  final String llmModel;
  final String pipelineMode;
  final String language;
  final int timeoutSec;
  final bool execute;

  factory AsrSettings.defaults() {
    return const AsrSettings(
      apiUrl: _apiUrlDefine,
      apiKey: _apiKeyDefine,
      asrModel: _asrModelDefine,
      llmModel: _llmModelDefine,
      pipelineMode: _pipelineModeDefine,
      language: _languageDefine,
      timeoutSec: _timeoutSecDefine,
      execute: _executeDefine,
    );
  }

  AsrSettings copyWith({
    String? apiUrl,
    String? apiKey,
    String? asrModel,
    String? llmModel,
    String? pipelineMode,
    String? language,
    int? timeoutSec,
    bool? execute,
  }) {
    return AsrSettings(
      apiUrl: apiUrl ?? this.apiUrl,
      apiKey: apiKey ?? this.apiKey,
      asrModel: asrModel ?? this.asrModel,
      llmModel: llmModel ?? this.llmModel,
      pipelineMode: pipelineMode ?? this.pipelineMode,
      language: language ?? this.language,
      timeoutSec: timeoutSec ?? this.timeoutSec,
      execute: execute ?? this.execute,
    );
  }

  static Future<AsrSettings> load() async {
    final defaults = AsrSettings.defaults();
    final prefs = await SharedPreferences.getInstance();

    return AsrSettings(
      apiUrl: prefs.getString(_apiUrlKey) ?? defaults.apiUrl,
      apiKey: prefs.getString(_apiKeyKey) ?? defaults.apiKey,
      asrModel: prefs.getString(_asrModelKey) ?? defaults.asrModel,
      llmModel: prefs.getString(_llmModelKey) ?? defaults.llmModel,
      pipelineMode: prefs.getString(_pipelineModeKey) ?? defaults.pipelineMode,
      language: prefs.getString(_languageKey) ?? defaults.language,
      timeoutSec: prefs.getInt(_timeoutSecKey) ?? defaults.timeoutSec,
      execute: prefs.getBool(_executeKey) ?? defaults.execute,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, apiUrl.trim());
    await prefs.setString(_apiKeyKey, apiKey.trim());
    await prefs.setString(_asrModelKey, asrModel.trim());
    await prefs.setString(_llmModelKey, llmModel.trim());
    await prefs.setString(_pipelineModeKey, pipelineMode.trim());
    await prefs.setString(_languageKey, language.trim());
    await prefs.setInt(_timeoutSecKey, timeoutSec);
    await prefs.setBool(_executeKey, execute);
  }
}
