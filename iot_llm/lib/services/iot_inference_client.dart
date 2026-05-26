import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class IoTInferenceClient {
  IoTInferenceClient({required this.baseUrl});

  final String baseUrl;
  final AudioRecorder _recorder = AudioRecorder();

  Uri get _healthUri => Uri.parse('$baseUrl/health');
  Uri get _inferUri => Uri.parse('$baseUrl/infer');

  Future<Map<String, dynamic>> health(
      {String? apiKey, int timeoutSec = 30}) async {
    final response = await http
        .get(
          _healthUri,
          headers: apiKey == null || apiKey.isEmpty
              ? null
              : <String, String>{'Authorization': 'Bearer $apiKey'},
        )
        .timeout(Duration(seconds: timeoutSec));
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> inferText({
    required String text,
    String? requestId,
    bool execute = false,
    String? apiKey,
    int timeoutSec = 120,
  }) async {
    final response = await http
        .post(
          _inferUri,
          headers: <String, String>{
            'Content-Type': 'application/json',
            if (apiKey != null && apiKey.isNotEmpty)
              'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode(<String, dynamic>{
            'request_id': requestId,
            'text': text,
            'execute': execute,
            'execute_flag': execute ? 1 : 0,
          }),
        )
        .timeout(Duration(seconds: timeoutSec));
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> inferAudioFile({
    required File audioFile,
    String? requestId,
    String? text,
    bool execute = false,
    String? apiKey,
    String audioFieldName = 'audio',
    Map<String, String>? extraFields,
    int timeoutSec = 120,
  }) async {
    final request = http.MultipartRequest('POST', _inferUri)
      ..fields['request_id'] = requestId ?? ''
      ..fields['execute'] = execute.toString()
      ..fields['execute_flag'] = execute ? '1' : '0';

    if (text != null && text.isNotEmpty) {
      request.fields['text'] = text;
    }

    if (apiKey != null && apiKey.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $apiKey';
    }

    if (extraFields != null) {
      request.fields.addAll(extraFields);
    }

    request.files.add(
      await http.MultipartFile.fromPath(
        audioFieldName,
        audioFile.path,
        contentType: audioFile.path.toLowerCase().endsWith('.wav')
            ? MediaType('audio', 'wav')
            : null,
        filename: audioFile.uri.pathSegments.isNotEmpty
            ? audioFile.uri.pathSegments.last
            : 'command.wav',
      ),
    );

    final streamedResponse = await request.send().timeout(
          Duration(seconds: timeoutSec),
        );
    final response = await http.Response.fromStream(streamedResponse);
    return _decodeResponse(response);
  }

  Future<String> startRecording({required String outputPath}) async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw Exception('Microphone permission not granted.');
    }

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: outputPath,
    );

    return outputPath;
  }

  Future<String> createTempWavPath({String prefix = 'flutter_command'}) async {
    final tempDir = await getTemporaryDirectory();
    return '${tempDir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.wav';
  }

  Future<File> stopRecording() async {
    final path = await _recorder.stop();
    if (path == null) {
      throw Exception('Recording did not produce a file.');
    }
    return File(path);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final body = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 400) {
      throw HttpException(
        'Inference request failed: ${response.statusCode} ${response.body}',
      );
    }
    return body;
  }

  Future<void> dispose() async {
    await _recorder.dispose();
  }
}
