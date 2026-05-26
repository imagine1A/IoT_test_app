import 'dart:io';

import 'package:iot_llm/services/asr_settings.dart';
import 'package:iot_llm/services/iot_inference_client.dart';

class AsrService {
  const AsrService();

  static const List<String> _orderedCommandTextKeys = <String>[
    'final_text',
    'text',
    'transcript',
    'command',
  ];

  static const List<String> _orderedTextKeys = <String>[
    'final_text',
    'response',
    'llm_text',
    'answer',
    'text',
    'transcript',
    'command',
    'result',
  ];

  Future<String> transcribeFile(String filePath) async {
    final settings = await AsrSettings.load();

    if (settings.apiUrl.isEmpty) {
      throw Exception(
        'ASR_API_URL is not configured. Start app with --dart-define=ASR_API_URL=<endpoint>.',
      );
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Audio file not found at: $filePath');
    }

    final client = IoTInferenceClient(baseUrl: _toBaseUrl(settings.apiUrl));

    final requestId = 'audio-${DateTime.now().millisecondsSinceEpoch}';

    Map<String, dynamic> response;
    try {
      response = await client.inferAudioFile(
        audioFile: file,
        requestId: requestId,
        execute: true,
        apiKey: settings.apiKey,
        timeoutSec: settings.timeoutSec,
        audioFieldName: 'audio',
        extraFields: <String, String>{
          'model': settings.asrModel,
          'asr_model': settings.asrModel,
          'llm_model': settings.llmModel,
          'pipeline': settings.pipelineMode,
          'language': settings.language,
        },
      );
    } on HttpException catch (e) {
      // Some backends expect the uploaded file under `file` instead of `audio`.
      if (!e.message.contains('500')) {
        rethrow;
      }

      response = await client.inferAudioFile(
        audioFile: file,
        requestId: requestId,
        execute: true,
        apiKey: settings.apiKey,
        timeoutSec: settings.timeoutSec,
        audioFieldName: 'file',
        extraFields: <String, String>{
          'model': settings.asrModel,
          'asr_model': settings.asrModel,
          'llm_model': settings.llmModel,
          'pipeline': settings.pipelineMode,
          'language': settings.language,
        },
      );
    }

    final text = _extractText(response);
    if (text == null) {
      throw Exception('Inference response had no text field: $response');
    }

    final executionState = _executionState(response);

    // Fast path: if server doesn't explicitly report a failure, trust first call.
    if (executionState == false) {
      final commandText = _extractCommandText(response) ?? text;

      final executeResponse = await client.inferText(
        requestId: 'exec-${DateTime.now().millisecondsSinceEpoch}',
        text: commandText,
        execute: true,
        apiKey: settings.apiKey,
        timeoutSec: settings.timeoutSec,
      );

      final executeText = _extractText(executeResponse);
      if (executeText != null && executeText.isNotEmpty) {
        return executeText;
      }
      return text;
    }

    return text;
  }

  Future<String> testConnection({AsrSettings? settings}) async {
    final effectiveSettings = settings ?? await AsrSettings.load();

    if (effectiveSettings.apiUrl.isEmpty) {
      throw Exception('Please set ASR API URL first.');
    }

    final client = IoTInferenceClient(
      baseUrl: _toBaseUrl(effectiveSettings.apiUrl),
    );

    try {
      final health = await client.health(
        apiKey: effectiveSettings.apiKey,
        timeoutSec: effectiveSettings.timeoutSec,
      );
      return 'Server reachable: $health';
    } on SocketException {
      throw Exception('Network error: could not reach inference server.');
    } on FormatException {
      throw Exception('Invalid URL format.');
    } on Exception {
      rethrow;
    }
  }

  String _toBaseUrl(String inputUrl) {
    final trimmed = inputUrl.trim();
    if (trimmed.isEmpty) {
      throw Exception('Inference URL cannot be empty.');
    }

    final withScheme = _ensureScheme(trimmed);

    Uri uri;
    try {
      uri = Uri.parse(withScheme);
    } on FormatException {
      throw Exception(
        'Invalid URL. Use format like http://192.168.1.10:8765',
      );
    }

    if (uri.host.isEmpty) {
      throw Exception(
        'Invalid URL host. Use format like http://192.168.1.10:8765',
      );
    }

    final segments = List<String>.from(uri.pathSegments);

    if (segments.isNotEmpty) {
      final last = segments.last.toLowerCase();
      if (last == 'infer' || last == 'health' || last == 'transcribe') {
        segments.removeLast();
      }
    }

    final normalized = uri.replace(pathSegments: segments);
    return normalized.toString().replaceFirst(RegExp(r'/$'), '');
  }

  String _ensureScheme(String url) {
    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(url);
    return hasScheme ? url : 'http://$url';
  }

  String? _extractText(Map<String, dynamic> response) {
    for (final key in _orderedTextKeys) {
      final value = response[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  String? _extractCommandText(Map<String, dynamic> response) {
    for (final key in _orderedCommandTextKeys) {
      final value = response[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  bool? _executionState(Map<String, dynamic> response) {
    const executionFlags = <String>[
      'executed',
      'execution_success',
      'action_executed',
      'did_execute',
    ];

    bool sawFlag = false;

    for (final key in executionFlags) {
      if (!response.containsKey(key)) {
        continue;
      }
      sawFlag = true;

      final value = response[key];
      if (value == true) {
        return true;
      }
      if (value is String) {
        final normalized = value.toLowerCase();
        if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
          return true;
        }
        if (normalized == 'false' || normalized == '0' || normalized == 'no') {
          return false;
        }
      }
      if (value is num && value == 1) {
        return true;
      }
      if (value is num && value == 0) {
        return false;
      }
    }

    if (!sawFlag) {
      return null;
    }

    return false;
  }
}
