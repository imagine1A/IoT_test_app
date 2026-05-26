import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:iot_llm/services/asr_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AudioRecorder _recorder = AudioRecorder();
  final AsrService _asrService = const AsrService();
  bool _isRecording = false;
  bool _isTranscribing = false;
  String _statusText = 'Tap Record to start.';
  String? _lastRecordingPath;
  String? _transcriptText;
  String? _activeRecordingPath;

  @override
  void initState() {
    super.initState();
    _cleanupStaleRecording();
  }

  @override
  void dispose() {
    _cleanupRecordingFile(path: _activeRecordingPath);
    _recorder.dispose();
    super.dispose();
  }

  Future<String> _getReusableRecordingPath() async {
    final tempDir = await getTemporaryDirectory();
    return '${tempDir.path}/latest_command.wav';
  }

  Future<void> _cleanupStaleRecording() async {
    final path = await _getReusableRecordingPath();
    await _cleanupRecordingFile(path: path);
  }

  Future<void> _cleanupRecordingFile({String? path}) async {
    if (path == null || path.isEmpty) {
      return;
    }

    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup only.
    }
  }

  Future<void> _toggleRecording() async {
    try {
      if (_isRecording) {
        final path = await _recorder.stop();
        setState(() {
          _isRecording = false;
          _lastRecordingPath = path;
          _transcriptText = null;
          _statusText = path == null
              ? 'Recording stopped, but no file path was returned.'
              : 'Saved: $path';
        });

        if (path != null) {
          await _transcribeRecording(path);
        }
        return;
      }

      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        setState(() {
          _statusText = 'Microphone permission was denied.';
        });
        return;
      }

      final filePath = await _getReusableRecordingPath();
      await _cleanupRecordingFile(path: filePath);

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: filePath,
      );

      setState(() {
        _activeRecordingPath = filePath;
        _isRecording = true;
        _statusText = 'Recording... tap Stop to finish.';
      });
    } catch (e) {
      setState(() {
        _isRecording = false;
        _statusText = 'Recording failed: $e';
      });
    }
  }

  Future<void> _transcribeRecording(String path) async {
    setState(() {
      _isTranscribing = true;
      _statusText = 'Transcribing audio...';
    });

    try {
      final transcript = await _asrService.transcribeFile(path);
      setState(() {
        _transcriptText = transcript;
        _statusText = 'Transcription complete.';
      });
    } catch (e) {
      setState(() {
        _statusText = 'Transcription failed: $e';
      });
    } finally {
      setState(() {
        _isTranscribing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Record your audio here'),
            const Gap(20),
            ElevatedButton(
              onPressed: _isTranscribing ? null : _toggleRecording,
              child: Text(_isRecording ? 'Stop' : 'Record'),
            ),
            const Gap(12),
            Text(
              _statusText,
              textAlign: TextAlign.center,
            ),
            if (_isTranscribing) ...[
              const Gap(8),
              const CircularProgressIndicator(),
            ],
            if (_lastRecordingPath != null) ...[
              const Gap(8),
              Text(
                _lastRecordingPath!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_transcriptText != null) ...[
              const Gap(16),
              const Text(
                'Transcript',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Gap(8),
              Text(
                _transcriptText!,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
