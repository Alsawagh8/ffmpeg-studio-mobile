import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

typedef _BuildJsonNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _BuildJsonDart = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _FreeStrNative = Void Function(Pointer<Utf8>);
typedef _FreeStrDart = void Function(Pointer<Utf8>);

class CommandResult {
  final List<String> args;
  final String preview;
  final List<String> warnings;

  CommandResult({
    required this.args,
    required this.preview,
    required this.warnings,
  });

  factory CommandResult.fromJson(Map<String, dynamic> j) {
    return CommandResult(
      args: (j['args'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      preview: j['preview']?.toString() ?? '',
      warnings: (j['warnings'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    );
  }
}

class RustCoreBridge {
  static DynamicLibrary? _lib;
  static _BuildJsonDart? _buildFn;
  static _FreeStrDart? _freeFn;

  static void init() {
    if (_lib != null) return;
    try {
      if (Platform.isAndroid) {
        _lib = DynamicLibrary.open('libffmpeg_studio_core.so');
      } else if (Platform.isIOS) {
        _lib = DynamicLibrary.process();
      } else if (Platform.isLinux) {
        _lib = DynamicLibrary.open('rust_core/target/release/libffmpeg_studio_core.so');
      }
      if (_lib != null) {
        _buildFn = _lib!.lookupFunction<_BuildJsonNative, _BuildJsonDart>('ffmpeg_studio_build_json');
        _freeFn = _lib!.lookupFunction<_FreeStrNative, _FreeStrDart>('ffmpeg_studio_free_str');
      }
    } catch (_) {
      _lib = null;
    }
  }

  static CommandResult buildCommand(Map<String, dynamic> req) {
    init();
    if (_buildFn != null && _freeFn != null) {
      final inPtr = jsonEncode(req).toNativeUtf8();
      final outPtr = _buildFn!(inPtr);
      malloc.free(inPtr);
      if (outPtr != nullptr) {
        final raw = outPtr.toDartString();
        _freeFn!(outPtr);
        return CommandResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    }
    return _fallbackBuild(req);
  }

  static CommandResult _fallbackBuild(Map<String, dynamic> req) {
    final args = <String>['-y'];
    final ts = (req['trim_start'] ?? '').toString().trim();
    final te = (req['trim_end'] ?? '').toString().trim();
    if (ts.isNotEmpty) args.addAll(['-ss', ts]);
    if (te.isNotEmpty) args.addAll(['-to', te]);
    args.addAll(['-i', (req['input_path'] ?? '').toString()]);
    final vc = (req['video_codec'] ?? 'copy').toString().split(' ').first;
    if (vc.startsWith('none')) {
      args.add('-vn');
    } else {
      args.addAll(['-c:v', vc]);
    }
    final ac = (req['audio_codec'] ?? 'copy').toString().split(' ').first;
    if (ac.startsWith('none')) {
      args.add('-an');
    } else {
      args.addAll(['-c:a', ac]);
    }
    args.add((req['output_path'] ?? '').toString());
    final preview = 'ffmpeg ${args.map((a) => a.contains(' ') ? '"$a"' : a).join(' ')}';
    return CommandResult(args: args, preview: preview, warnings: []);
  }
}
