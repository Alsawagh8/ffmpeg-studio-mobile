import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';
import 'rust_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FFmpegKitExtended.initialize();
  RustCoreBridge.init();
  runApp(const FfmpegStudioApp());
}

class FfmpegStudioApp extends StatefulWidget {
  const FfmpegStudioApp({super.key});
  @override
  State<FfmpegStudioApp> createState() => _FfmpegStudioAppState();
}

class _FfmpegStudioAppState extends State<FfmpegStudioApp> {
  bool isArabic = true;
  ThemeMode themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FFmpeg Studio',
      locale: isArabic ? const Locale('ar') : const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blueAccent, brightness: Brightness.light),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueAccent,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000),
        cardColor: const Color(0xFF141419),
      ),
      home: StudioHomePage(
        isArabic: isArabic,
        onToggleLang: () => setState(() => isArabic = !isArabic),
        onToggleTheme: () => setState(() => themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
      ),
    );
  }
}

class StudioHomePage extends StatefulWidget {
  final bool isArabic;
  final VoidCallback onToggleLang;
  final VoidCallback onToggleTheme;
  const StudioHomePage({super.key, required this.isArabic, required this.onToggleLang, required this.onToggleTheme});
  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends State<StudioHomePage> with WidgetsBindingObserver {
  String inputPath = '';
  String thumbPath = '';
  String mediaDetails = '';
  String format = 'mkv';
  String videoCodec = 'hevc_mediacodec (GPU)';
  List<String> availableVideoCodecs = [
    'copy',
    'hevc_mediacodec (GPU)',
    'h264_mediacodec (GPU)',
    'av1_mediacodec (GPU)',
    'libsvtav1',
    'libx265',
    'libx264',
    'libvpx-vp9',
    'prores_ks (Proxy - 0)',
    'prores_ks (LT - 1)',
    'prores_ks (Standard - 2)',
    'prores_ks (HQ - 3)',
    'prores_ks (4444 - 4)',
    'prores',
    'prores_aw',
    'none',
  ];
  String crf = '';
  String crfPreset = '';
  bool customCrf = false;
  String vBitrate = '';
  String vBitratePreset = '';
  bool customVBitrate = false;
  String fps = '';
  String preset = '';
  String bitDepth = '8';
  String chroma = '420';
  String trimStart = '';
  String trimEnd = '';
  String audioCodec = 'aac';
  String audioBitrate = '192k';
  String audioBitratePreset = '192k';
  bool customAudioBitrate = false;
  String audioChannels = '';
  String sampleRate = '';
  String volumeDb = '';
  bool loudnorm = false;
  String subPath = '';
  int subMode = 0;
  String subSize = '';
  String subColor = '';
  String subDelay = '';
  String subLang = 'ara';
  String vfChain = '';
  String afChain = '';
  String extraGlobal = '';
  String extraVideo = '';
  String imgFormat = 'avif';
  double imgQuality = 85;
  final cmdCtrl = TextEditingController();
  List<String> warnings = [];
  bool isRunning = false;
  bool _cancelRequested = false;
  FFmpegSession? _activeSession;
  Process? _activeProcess;
  double progress = 0.0;
  double mediaDurationSec = 0.0;
  String statusText = '';

  bool get ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cleanTempCache(keepThumb: false);
    _requestStoragePermissions();
    _detectAvailableEncoders();
    statusText = ar ? 'جاهز للعمل' : 'Ready';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cmdCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestStoragePermissions() async {
    if (!Platform.isAndroid) return;
    try {
      if (!await Permission.manageExternalStorage.isGranted) {
        await Permission.manageExternalStorage.request();
      }
      await [Permission.storage, Permission.videos, Permission.audio, Permission.photos].request();
    } catch (_) {}
  }

  Future<void> _cleanTempCache({bool keepThumb = true}) async {
    if (keepThumb) return;
    try {
      final tmp = await getTemporaryDirectory();
      if (await tmp.exists()) {
        await for (final entity in tmp.list()) {
          await entity.delete(recursive: true);
        }
      }
    } catch (_) {}
  }

  Future<void> _detectAvailableEncoders() async {
    try {
      final session = FFmpegKit.execute('-hide_banner -encoders');
      final out = session.getLogs() ?? '';
      final candidates = [
        'hevc_mediacodec',
        'h264_mediacodec',
        'av1_mediacodec',
        'libsvtav1',
        'libx265',
        'libx264',
        'libvpx-vp9',
        'prores_ks',
        'prores',
        'prores_aw',
        'libaom-av1',
      ];
      final found = <String>['copy'];
      for (final c in candidates) {
        if (out.contains(c)) {
          if (c == 'prores_ks') {
            found.addAll([
              'prores_ks (Proxy - 0)',
              'prores_ks (LT - 1)',
              'prores_ks (Standard - 2)',
              'prores_ks (HQ - 3)',
              'prores_ks (4444 - 4)',
    'prores',
    'prores_aw',
            ]);
          } else {
            found.add(c.endsWith('_mediacodec') ? '$c (GPU)' : c);
          }
        }
      }
      found.add('none');
      if (found.length > 2 && mounted) {
        setState(() {
          availableVideoCodecs = found;
          if (!availableVideoCodecs.contains(videoCodec)) {
            videoCodec = availableVideoCodecs[1];
          }
        });
      }
    } catch (_) {}
  }

  void _resetAllFields() {
    if (!mounted) return;
    _cleanTempCache(keepThumb: false);
    setState(() {
      inputPath = '';
      thumbPath = '';
      mediaDetails = '';
      format = 'mkv';
      videoCodec = availableVideoCodecs.length > 1 ? availableVideoCodecs[1] : 'copy';
      crf = '';
      crfPreset = '';
      customCrf = false;
      vBitrate = '';
      vBitratePreset = '';
      customVBitrate = false;
      fps = '';
      preset = '';
      bitDepth = '8';
      chroma = '420';
      trimStart = '';
      trimEnd = '';
      audioCodec = 'aac';
      audioBitrate = '192k';
      audioBitratePreset = '192k';
      customAudioBitrate = false;
      audioChannels = '';
      sampleRate = '';
      volumeDb = '';
      loudnorm = false;
      subPath = '';
      subMode = 0;
      vfChain = '';
      afChain = '';
      extraGlobal = '';
      extraVideo = '';
      cmdCtrl.clear();
      warnings = [];
      progress = 0.0;
      mediaDurationSec = 0.0;
      statusText = ar ? 'جاهز للعمل' : 'Ready';
    });
  }

  Future<String> _buildOutputPath() async {
    Directory? dir;
    if (Platform.isAndroid) {
      dir = Directory('/storage/emulated/0/Download/FFmpegStudio');
      if (!await dir.exists()) await dir.create(recursive: true);
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    final baseName = inputPath.isEmpty ? 'output' : inputPath.split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
    var candidate = '${dir.path}/$baseName(1).$format';
    var idx = 2;
    while (await File(candidate).exists()) {
      candidate = '${dir.path}/$baseName($idx).$format';
      idx++;
    }
    return candidate;
  }

  List<String> _computeHardwareWarnings() {
    final w = <String>[];
    final vc = videoCodec.toLowerCase();
    if (vc.contains('svtav1') || vc.contains('mediacodec')) {
      if (chroma != '420') chroma = '420';
    }
    if (vc.contains('h264_mediacodec') || vc.contains('libvpx')) {
      if (bitDepth == '10') bitDepth = '8';
    }
    if (vc.startsWith('prores')) {
      bitDepth = '10';
      chroma = vc.contains('4444') ? '444' : '422';
      if (format != 'mov' && format != 'mkv') {
        w.add(ar
            ? '⚠️ ترميز ProRes يتطلب حاوية MOV أو MKV (حاوية ${format.toUpperCase()} لا تدعمه).'
            : '⚠️ ProRes requires MOV or MKV container (${format.toUpperCase()} is incompatible).');
      }
    }
    return w;
  }

  Future<void> _refreshCommand() async {
    final hwWarns = _computeHardwareWarnings();
    if (inputPath.isEmpty) {
      setState(() => warnings = hwWarns);
      return;
    }
    final outPath = await _buildOutputPath();
    final res = RustCoreBridge.buildCommand({
      'input_path': inputPath,
      'output_path': outPath,
      'format': format,
      'video_codec': videoCodec,
      'crf': crf,
      'video_bitrate': vBitrate,
      'fps': fps,
      'preset': preset,
      'bit_depth': bitDepth,
      'chroma': chroma,
      'extra_video_args': extraVideo,
      'trim_start': trimStart,
      'trim_end': trimEnd,
      'audio_codec': audioCodec,
      'audio_bitrate': audioBitrate,
      'audio_channels': audioChannels,
      'sample_rate': sampleRate,
      'volume_db': volumeDb,
      'loudnorm': loudnorm,
      'sub_path': subPath,
      'sub_mode': subMode,
      'sub_font_size': subSize,
      'sub_color': subColor,
      'sub_delay': subDelay,
      'sub_lang': subLang,
      'vf_chain': vfChain,
      'af_chain': afChain,
      'extra_global_args': extraGlobal,
      'is_arabic': ar,
    });
    setState(() {
      cmdCtrl.text = res.preview;
      warnings = [...hwWarns, ...res.warnings];
    });
  }

  Future<void> _pickInputFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, allowCompression: false);
    if (res != null && res.files.single.path != null) {
      final path = res.files.single.path!;
      setState(() {
        inputPath = path;
        thumbPath = '';
        mediaDetails = ar ? '⏳ جاري قراءة معلومات الملف...' : '⏳ Probing media info...';
      });
      await _refreshCommand();

      final pLog = StringBuffer();
      final double szMb = (await File(path).length()) / 1048576.0;
      FFmpegKit.executeAsync(
        '-hide_banner -i "$path"',
        onLog: (log) => pLog.writeln(log.message),
        onComplete: (_) async {
          final pOut = pLog.toString();
          final bool hasVideo = pOut.contains('Video:');
          double dur = 0.0;
          final durMatch = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
          if (durMatch != null) {
            dur = (int.parse(durMatch.group(1)!) * 3600) +
                (int.parse(durMatch.group(2)!) * 60) +
                (double.tryParse(durMatch.group(3)!) ?? 0.0);
          }
          final streamLines = <String>[];
          for (final m in RegExp(r'Stream #[^\n]+?: (Video|Audio|Subtitle): ([^\n]+)').allMatches(pOut)) {
            streamLines.add('• ${m.group(1)}: ${(m.group(2) ?? '').trim()}');
          }
          if (!mounted) return;
          setState(() {
            mediaDurationSec = dur;
            mediaDetails = [
              '${ar ? "الحجم" : "Size"}: ${szMb.toStringAsFixed(1)} MB | ${ar ? "المدة" : "Duration"}: ${(dur ~/ 60).toString().padLeft(2, '0')}:${(dur.toInt() % 60).toString().padLeft(2, '0')}',
              ...streamLines,
            ].join('\n');
          });
          if (hasVideo) {
            final tmp = await getTemporaryDirectory();
            final outThumb = '${tmp.path}/preview_${DateTime.now().millisecondsSinceEpoch}.jpg';
            final seekSec = dur > 4 ? (dur * 0.25).toStringAsFixed(1) : '0';
            FFmpegKit.executeAsync(
              '-y -ss $seekSec -i "$path" -frames:v 1 -q:v 4 "$outThumb"',
              onComplete: (_) async {
                if (await File(outThumb).exists() && mounted) {
                  setState(() => thumbPath = outThumb);
                }
              },
            );
          }
        },
      );
    }
  }

  void _showErrorDialog(String details) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
        title: Text(ar ? 'خطأ في المعالجة' : 'Encoding Error'),
        content: SingleChildScrollView(
          child: SelectableText(
            details.trim().isEmpty ? (ar ? 'فشلت عملية FFmpeg.' : 'FFmpeg process failed.') : details.trim(),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: details));
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.copy),
            label: Text(ar ? 'نسخ الخطأ' : 'Copy'),
          ),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ar ? 'إغلاق' : 'Close')),
        ],
      ),
    );
  }

  Future<String?> _findEmbeddedFfmpegBin() async {
    if (!Platform.isAndroid) return null;
    try {
      final maps = await File('/proc/self/maps').readAsLines();
      for (final line in maps) {
        final idx = line.indexOf('/data/');
        if (idx != -1 && line.contains('/lib/arm64/')) {
          final soPath = line.substring(idx).trim();
          final libDir = File(soPath).parent.path;
          final bin = File('$libDir/libffmpeg_exec.so');
          if (await bin.exists()) return bin.path;
        }
      }
    } catch (_) {}
    return null;
  }

  List<String> _splitArgs(String cmd) {
    final args = <String>[];
    final buf = StringBuffer();
    bool inQ = false;
    String qChar = '"';
    for (int i = 0; i < cmd.length; i++) {
      final c = cmd[i];
      if (inQ) {
        if (c == qChar) {
          inQ = false;
        } else {
          buf.write(c);
        }
      } else if (c == '"' || c == "'") {
        inQ = true;
        qChar = c;
      } else if (c.trim().isEmpty) {
        if (buf.isNotEmpty) {
          args.add(buf.toString());
          buf.clear();
        }
      } else {
        buf.write(c);
      }
    }
    if (buf.isNotEmpty) args.add(buf.toString());
    return args;
  }

  Future<void> _startEncoding() async {
    final raw = cmdCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => statusText = ar ? '⚠️ اختر ملف مصدر أولاً!' : '⚠️ Select a source file first!');
      return;
    }
    final cmd = raw.startsWith('ffmpeg ') ? raw.substring(7) : raw;
    setState(() {
      isRunning = true;
      _cancelRequested = false;
      progress = 0.0;
      statusText = ar ? '⏳ جاري المعالجة...' : '⏳ Encoding...';
    });

    final useEmbedded = cmd.contains('libsvtav1') || cmd.toLowerCase().endsWith('.webp"') || cmd.toLowerCase().endsWith('.webp');
    if (useEmbedded) {
      final binPath = await _findEmbeddedFfmpegBin();
      if (binPath != null) {
        final logBuf = StringBuffer();
        final proc = await Process.start(binPath, _splitArgs(cmd));
        _activeProcess = proc;
        proc.stderr.transform(const SystemEncoding().decoder).listen((chunk) {
          logBuf.writeln(chunk);
          final m = RegExp(r'time=(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(chunk);
          if (m != null && mediaDurationSec > 0 && mounted && !_cancelRequested) {
            final sec = (int.parse(m.group(1)!) * 3600) + (int.parse(m.group(2)!) * 60) + (double.tryParse(m.group(3)!) ?? 0.0);
            final r = (sec / mediaDurationSec).clamp(0.0, 1.0);
            setState(() { progress = r; statusText = '${(r * 100).toStringAsFixed(1)}%'; });
          }
        });
        final code = await proc.exitCode;
        _activeProcess = null;
        if (!mounted) return;
        setState(() {
          isRunning = false;
          if (_cancelRequested) {
            statusText = ar ? '⏹️ تم إيقاف التحويل بنظافة (q).' : '⏹️ Stopped cleanly (q).';
          } else if (code == 0) {
            progress = 1.0;
            statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!';
          } else {
            statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.';
            final lines = logBuf.toString().split('\n').where((l) => l.trim().isNotEmpty).toList();
            final tail = lines.length > 8 ? lines.sublist(lines.length - 8).join('\n') : lines.join('\n');
            _showErrorDialog(tail);
          }
        });
        return;
      }
    }
    final logBuf = StringBuffer();
    _activeSession = await FFmpegKit.executeAsync(
      cmd,
      onComplete: (session) async {
        final rc = session.getReturnCode();
        final logs = logBuf.toString().isNotEmpty ? logBuf.toString() : (session.getLogs() ?? '');
        await _cleanTempCache(keepThumb: true);
        if (!mounted) return;
        setState(() {
          isRunning = false;
          if (ReturnCode.isSuccess(rc)) {
            progress = 1.0;
            statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!';
          } else if (ReturnCode.isCancel(rc)) {
            statusText = ar ? '⏹️ تم إيقاف التحويل.' : '⏹️ Encoding cancelled.';
          } else {
            statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.';
            final lines = logs.split('\n').where((l) => l.trim().isNotEmpty).toList();
            final tail = lines.length > 8 ? lines.sublist(lines.length - 8).join('\n') : lines.join('\n');
            _showErrorDialog(tail);
          }
        });
      },
      onLog: (log) => logBuf.writeln(log.message),
      onStatistics: (stats) {
        if (mediaDurationSec > 0 && mounted && !_cancelRequested) {
          final r = ((stats.time / 1000.0) / mediaDurationSec).clamp(0.0, 1.0);
          setState(() {
            progress = r;
            statusText = '${(r * 100).toStringAsFixed(1)}%';
          });
        }
      },
    );
  }

  Future<void> _stopEncoding() async {
    _cancelRequested = true;
    if (_activeProcess != null) {
      try {
        _activeProcess!.stdin.writeln('q');
        await _activeProcess!.stdin.flush();
      } catch (_) {
        _activeProcess?.kill();
      }
    }
    final s = _activeSession;
    _activeSession = null;
    s?.cancel();
    setState(() {
      isRunning = false;
      statusText = ar ? '⏹️ تم إيقاف التحويل.' : '⏹️ Encoding stopped.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FFmpeg Studio',
      locale: isArabic ? const Locale('ar') : const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blueAccent, brightness: Brightness.light),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueAccent,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000),
        cardColor: const Color(0xFF141419),
      ),
      home: StudioHomePage(
        isArabic: isArabic,
        onToggleLang: () => setState(() => isArabic = !isArabic),
        onToggleTheme: () => setState(() => themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
      ),
    );
  }
}

class StudioHomePage extends StatefulWidget {
  final bool isArabic;
  final VoidCallback onToggleLang;
  final VoidCallback onToggleTheme;
  const StudioHomePage({super.key, required this.isArabic, required this.onToggleLang, required this.onToggleTheme});
  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends State<StudioHomePage> with WidgetsBindingObserver {
  String inputPath = '';
  String thumbPath = '';
  String mediaDetails = '';
  String format = 'mkv';
  String videoCodec = 'hevc_mediacodec (GPU)';
  List<String> availableVideoCodecs = [
    'copy',
    'hevc_mediacodec (GPU)',
    'h264_mediacodec (GPU)',
    'av1_mediacodec (GPU)',
    'libsvtav1',
    'libx265',
    'libx264',
    'libvpx-vp9',
    'prores_ks (Proxy - 0)',
    'prores_ks (LT - 1)',
    'prores_ks (Standard - 2)',
    'prores_ks (HQ - 3)',
    'prores_ks (4444 - 4)',
    'prores',
    'prores_aw',
    'none',
  ];
  String crf = '';
  String crfPreset = '';
  bool customCrf = false;
  String vBitrate = '';
  String vBitratePreset = '';
  bool customVBitrate = false;
  String fps = '';
  String preset = '';
  String bitDepth = '8';
  String chroma = '420';
  String trimStart = '';
  String trimEnd = '';
  String audioCodec = 'aac';
  String audioBitrate = '192k';
  String audioBitratePreset = '192k';
  bool customAudioBitrate = false;
  String audioChannels = '';
  String sampleRate = '';
  String volumeDb = '';
  bool loudnorm = false;
  String subPath = '';
  int subMode = 0;
  String subSize = '';
  String subColor = '';
  String subDelay = '';
  String subLang = 'ara';
  String vfChain = '';
  String afChain = '';
  String extraGlobal = '';
  String extraVideo = '';
  String imgFormat = 'avif';
  double imgQuality = 85;
  final cmdCtrl = TextEditingController();
  List<String> warnings = [];
  bool isRunning = false;
  bool _cancelRequested = false;
  FFmpegSession? _activeSession;
  Process? _activeProcess;
  double progress = 0.0;
  double mediaDurationSec = 0.0;
  String statusText = '';

  bool get ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cleanTempCache(keepThumb: false);
    _requestStoragePermissions();
    _detectAvailableEncoders();
    statusText = ar ? 'جاهز للعمل' : 'Ready';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cmdCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestStoragePermissions() async {
    if (!Platform.isAndroid) return;
    try {
      if (!await Permission.manageExternalStorage.isGranted) {
        await Permission.manageExternalStorage.request();
      }
      await [Permission.storage, Permission.videos, Permission.audio, Permission.photos].request();
    } catch (_) {}
  }

  Future<void> _cleanTempCache({bool keepThumb = true}) async {
    if (keepThumb) return;
    try {
      final tmp = await getTemporaryDirectory();
      if (await tmp.exists()) {
        await for (final entity in tmp.list()) {
          await entity.delete(recursive: true);
        }
      }
    } catch (_) {}
  }

  Future<void> _detectAvailableEncoders() async {
    try {
      final session = FFmpegKit.execute('-hide_banner -encoders');
      final out = session.getLogs() ?? '';
      final candidates = [
        'hevc_mediacodec',
        'h264_mediacodec',
        'av1_mediacodec',
        'libsvtav1',
        'libx265',
        'libx264',
        'libvpx-vp9',
        'prores_ks',
        'prores',
        'prores_aw',
        'libaom-av1',
      ];
      final found = <String>['copy'];
      for (final c in candidates) {
        if (out.contains(c)) {
          if (c == 'prores_ks') {
            found.addAll([
              'prores_ks (Proxy - 0)',
              'prores_ks (LT - 1)',
              'prores_ks (Standard - 2)',
              'prores_ks (HQ - 3)',
              'prores_ks (4444 - 4)',
    'prores',
    'prores_aw',
            ]);
          } else {
            found.add(c.endsWith('_mediacodec') ? '$c (GPU)' : c);
          }
        }
      }
      found.add('none');
      if (found.length > 2 && mounted) {
        setState(() {
          availableVideoCodecs = found;
          if (!availableVideoCodecs.contains(videoCodec)) {
            videoCodec = availableVideoCodecs[1];
          }
        });
      }
    } catch (_) {}
  }

  void _resetAllFields() {
    if (!mounted) return;
    _cleanTempCache(keepThumb: false);
    setState(() {
      inputPath = '';
      thumbPath = '';
      mediaDetails = '';
      format = 'mkv';
      videoCodec = availableVideoCodecs.length > 1 ? availableVideoCodecs[1] : 'copy';
      crf = '';
      crfPreset = '';
      customCrf = false;
      vBitrate = '';
      vBitratePreset = '';
      customVBitrate = false;
      fps = '';
      preset = '';
      bitDepth = '8';
      chroma = '420';
      trimStart = '';
      trimEnd = '';
      audioCodec = 'aac';
      audioBitrate = '192k';
      audioBitratePreset = '192k';
      customAudioBitrate = false;
      audioChannels = '';
      sampleRate = '';
      volumeDb = '';
      loudnorm = false;
      subPath = '';
      subMode = 0;
      vfChain = '';
      afChain = '';
      extraGlobal = '';
      extraVideo = '';
      cmdCtrl.clear();
      warnings = [];
      progress = 0.0;
      mediaDurationSec = 0.0;
      statusText = ar ? 'جاهز للعمل' : 'Ready';
    });
  }

  Future<String> _buildOutputPath() async {
    Directory? dir;
    if (Platform.isAndroid) {
      dir = Directory('/storage/emulated/0/Download/FFmpegStudio');
      if (!await dir.exists()) await dir.create(recursive: true);
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    final baseName = inputPath.isEmpty ? 'output' : inputPath.split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
    var candidate = '${dir.path}/$baseName(1).$format';
    var idx = 2;
    while (await File(candidate).exists()) {
      candidate = '${dir.path}/$baseName($idx).$format';
      idx++;
    }
    return candidate;
  }

  List<String> _computeHardwareWarnings() {
    final w = <String>[];
    final vc = videoCodec.toLowerCase();
    if (vc.contains('svtav1') || vc.contains('mediacodec')) {
      if (chroma != '420') chroma = '420';
    }
    if (vc.contains('h264_mediacodec') || vc.contains('libvpx')) {
      if (bitDepth == '10') bitDepth = '8';
    }
    if (vc.startsWith('prores')) {
      bitDepth = '10';
      chroma = vc.contains('4444') ? '444' : '422';
      if (format != 'mov' && format != 'mkv') {
        w.add(ar
            ? '⚠️ ترميز ProRes يتطلب حاوية MOV أو MKV (حاوية ${format.toUpperCase()} لا تدعمه).'
            : '⚠️ ProRes requires MOV or MKV container (${format.toUpperCase()} is incompatible).');
      }
    }
    return w;
  }

  Future<void> _refreshCommand() async {
    final hwWarns = _computeHardwareWarnings();
    if (inputPath.isEmpty) {
      setState(() => warnings = hwWarns);
      return;
    }
    final outPath = await _buildOutputPath();
    final res = RustCoreBridge.buildCommand({
      'input_path': inputPath,
      'output_path': outPath,
      'format': format,
      'video_codec': videoCodec,
      'crf': crf,
      'video_bitrate': vBitrate,
      'fps': fps,
      'preset': preset,
      'bit_depth': bitDepth,
      'chroma': chroma,
      'extra_video_args': extraVideo,
      'trim_start': trimStart,
      'trim_end': trimEnd,
      'audio_codec': audioCodec,
      'audio_bitrate': audioBitrate,
      'audio_channels': audioChannels,
      'sample_rate': sampleRate,
      'volume_db': volumeDb,
      'loudnorm': loudnorm,
      'sub_path': subPath,
      'sub_mode': subMode,
      'sub_font_size': subSize,
      'sub_color': subColor,
      'sub_delay': subDelay,
      'sub_lang': subLang,
      'vf_chain': vfChain,
      'af_chain': afChain,
      'extra_global_args': extraGlobal,
      'is_arabic': ar,
    });
    setState(() {
      cmdCtrl.text = res.preview;
      warnings = [...hwWarns, ...res.warnings];
    });
  }

  Future<void> _pickInputFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, allowCompression: false);
    if (res != null && res.files.single.path != null) {
      final path = res.files.single.path!;
      setState(() {
        inputPath = path;
        thumbPath = '';
        mediaDetails = ar ? '⏳ جاري قراءة معلومات الملف...' : '⏳ Probing media info...';
      });
      await _refreshCommand();

      final pLog = StringBuffer();
      final double szMb = (await File(path).length()) / 1048576.0;
      FFmpegKit.executeAsync(
        '-hide_banner -i "$path"',
        onLog: (log) => pLog.writeln(log.message),
        onComplete: (_) async {
          final pOut = pLog.toString();
          final bool hasVideo = pOut.contains('Video:');
          double dur = 0.0;
          final durMatch = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
          if (durMatch != null) {
            dur = (int.parse(durMatch.group(1)!) * 3600) +
                (int.parse(durMatch.group(2)!) * 60) +
                (double.tryParse(durMatch.group(3)!) ?? 0.0);
          }
          final streamLines = <String>[];
          for (final m in RegExp(r'Stream #[^\n]+?: (Video|Audio|Subtitle): ([^\n]+)').allMatches(pOut)) {
            streamLines.add('• ${m.group(1)}: ${(m.group(2) ?? '').trim()}');
          }
          if (!mounted) return;
          setState(() {
            mediaDurationSec = dur;
            mediaDetails = [
              '${ar ? "الحجم" : "Size"}: ${szMb.toStringAsFixed(1)} MB | ${ar ? "المدة" : "Duration"}: ${(dur ~/ 60).toString().padLeft(2, '0')}:${(dur.toInt() % 60).toString().padLeft(2, '0')}',
              ...streamLines,
            ].join('\n');
          });
          if (hasVideo) {
            final tmp = await getTemporaryDirectory();
            final outThumb = '${tmp.path}/preview_${DateTime.now().millisecondsSinceEpoch}.jpg';
            final seekSec = dur > 4 ? (dur * 0.25).toStringAsFixed(1) : '0';
            FFmpegKit.executeAsync(
              '-y -ss $seekSec -i "$path" -frames:v 1 -q:v 4 "$outThumb"',
              onComplete: (_) async {
                if (await File(outThumb).exists() && mounted) {
                  setState(() => thumbPath = outThumb);
                }
              },
            );
          }
        },
      );
    }
  }

  void _showErrorDialog(String details) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
        title: Text(ar ? 'خطأ في المعالجة' : 'Encoding Error'),
        content: SingleChildScrollView(
          child: SelectableText(
            details.trim().isEmpty ? (ar ? 'فشلت عملية FFmpeg.' : 'FFmpeg process failed.') : details.trim(),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: details));
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.copy),
            label: Text(ar ? 'نسخ الخطأ' : 'Copy'),
          ),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ar ? 'إغلاق' : 'Close')),
        ],
      ),
    );
  }

  Future<String?> _findEmbeddedFfmpegBin() async {
    if (!Platform.isAndroid) return null;
    try {
      final maps = await File('/proc/self/maps').readAsLines();
      for (final line in maps) {
        final idx = line.indexOf('/data/');
        if (idx != -1 && line.contains('/lib/arm64/')) {
          final soPath = line.substring(idx).trim();
          final libDir = File(soPath).parent.path;
          final bin = File('$libDir/libffmpeg_exec.so');
          if (await bin.exists()) return bin.path;
        }
      }
    } catch (_) {}
    return null;
  }

  List<String> _splitArgs(String cmd) {
    final args = <String>[];
    final buf = StringBuffer();
    bool inQ = false;
    String qChar = '"';
    for (int i = 0; i < cmd.length; i++) {
      final c = cmd[i];
      if (inQ) {
        if (c == qChar) {
          inQ = false;
        } else {
          buf.write(c);
        }
      } else if (c == '"' || c == "'") {
        inQ = true;
        qChar = c;
      } else if (c.trim().isEmpty) {
        if (buf.isNotEmpty) {
          args.add(buf.toString());
          buf.clear();
        }
      } else {
        buf.write(c);
      }
    }
    if (buf.isNotEmpty) args.add(buf.toString());
    return args;
  }

  Future<void> _startEncoding() async {
    final raw = cmdCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => statusText = ar ? '⚠️ اختر ملف مصدر أولاً!' : '⚠️ Select a source file first!');
      return;
    }
    final cmd = raw.startsWith('ffmpeg ') ? raw.substring(7) : raw;
    setState(() {
      isRunning = true;
      _cancelRequested = false;
      progress = 0.0;
      statusText = ar ? '⏳ جاري المعالجة...' : '⏳ Encoding...';
    });

    final useEmbedded = cmd.contains('libsvtav1') || cmd.toLowerCase().endsWith('.webp"') || cmd.toLowerCase().endsWith('.webp');
    if (useEmbedded) {
      final binPath = await _findEmbeddedFfmpegBin();
      if (binPath != null) {
        final logBuf = StringBuffer();
        final proc = await Process.start(binPath, _splitArgs(cmd));
        _activeProcess = proc;
        proc.stderr.transform(const SystemEncoding().decoder).listen((chunk) {
          logBuf.writeln(chunk);
          final m = RegExp(r'time=(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(chunk);
          if (m != null && mediaDurationSec > 0 && mounted && !_cancelRequested) {
            final sec = (int.parse(m.group(1)!) * 3600) + (int.parse(m.group(2)!) * 60) + (double.tryParse(m.group(3)!) ?? 0.0);
            final r = (sec / mediaDurationSec).clamp(0.0, 1.0);
            setState(() { progress = r; statusText = '${(r * 100).toStringAsFixed(1)}%'; });
          }
        });
        final code = await proc.exitCode;
        _activeProcess = null;
        if (!mounted) return;
        setState(() {
          isRunning = false;
          if (_cancelRequested) {
            statusText = ar ? '⏹️ تم إيقاف التحويل بنظافة (q).' : '⏹️ Stopped cleanly (q).';
          } else if (code == 0) {
            progress = 1.0;
            statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!';
          } else {
            statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.';
            final lines = logBuf.toString().split('\n').where((l) => l.trim().isNotEmpty).toList();
            final tail = lines.length > 8 ? lines.sublist(lines.length - 8).join('\n') : lines.join('\n');
            _showErrorDialog(tail);
          }
        });
        return;
      }
    }
    final logBuf = StringBuffer();
    _activeSession = await FFmpegKit.executeAsync(
      cmd,
      onComplete: (session) async {
        final rc = session.getReturnCode();
        final logs = logBuf.toString().isNotEmpty ? logBuf.toString() : (session.getLogs() ?? '');
        await _cleanTempCache(keepThumb: true);
        if (!mounted) return;
        setState(() {
          isRunning = false;
          if (ReturnCode.isSuccess(rc)) {
            progress = 1.0;
            statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!';
          } else if (ReturnCode.isCancel(rc)) {
            statusText = ar ? '⏹️ تم إيقاف التحويل.' : '⏹️ Encoding cancelled.';
          } else {
            statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.';
            final lines = logs.split('\n').where((l) => l.trim().isNotEmpty).toList();
            final tail = lines.length > 8 ? lines.sublist(lines.length - 8).join('\n') : lines.join('\n');
            _showErrorDialog(tail);
          }
        });
      },
      onLog: (log) => logBuf.writeln(log.message),
      onStatistics: (stats) {
        if (mediaDurationSec > 0 && mounted && !_cancelRequested) {
          final r = ((stats.time / 1000.0) / mediaDurationSec).clamp(0.0, 1.0);
          setState(() {
            progress = r;
            statusText = '${(r * 100).toStringAsFixed(1)}%';
          });
        }
      },
    );
  }

  Future<void> _stopEncoding() async {
    _cancelRequested = true;
    _activeSession?.cancel();
    setState(() {
      statusText = ar ? '⏳ جاري إيقاف المعالجة...' : '⏳ Stopping...';
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (isRunning) _activeSession?.cancel();
        await _cleanTempCache(keepThumb: false);
        _resetAllFields();
        SystemNavigator.pop();
      },
      child: DefaultTabController(
        length: 6,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('FFmpeg Studio', style: TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(icon: const Icon(Icons.refresh), onPressed: _resetAllFields, tooltip: ar ? 'إعادة ضبط' : 'Reset'),
              IconButton(icon: const Icon(Icons.brightness_6), onPressed: widget.onToggleTheme),
              TextButton(onPressed: widget.onToggleLang, child: Text(ar ? 'EN' : 'عربي', style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
            bottom: TabBar(
              isScrollable: true,
              tabs: [
                Tab(icon: const Icon(Icons.folder_open), text: ar ? 'الملف والصيغة' : 'File & Format'),
                Tab(icon: const Icon(Icons.movie), text: ar ? 'الفيديو' : 'Video'),
                Tab(icon: const Icon(Icons.audiotrack), text: ar ? 'الصوت' : 'Audio'),
                Tab(icon: const Icon(Icons.subtitles), text: ar ? 'الترجمة' : 'Subtitles'),
                Tab(icon: const Icon(Icons.tune), text: ar ? 'الفلاتر والأوامر' : 'Filters & Flags'),
                Tab(icon: const Icon(Icons.image), text: ar ? 'الصور' : 'Images'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _KeepAliveTab(child: _buildGeneralTab()),
              _KeepAliveTab(child: _buildVideoTab()),
              _KeepAliveTab(child: _buildAudioTab()),
              _KeepAliveTab(child: _buildSubtitlesTab()),
              _KeepAliveTab(child: _buildFiltersTab()),
              _KeepAliveTab(child: _buildImagesTab()),
            ],
          ),
          bottomNavigationBar: _buildBottomBar(),
        ),
      ),
    );
  }

  Widget _buildGeneralTab() {
    const formats = ['mkv', 'mp4', 'webm', 'mov', 'avi', 'mp3', 'm4a', 'flac', 'wav', 'opus', 'gif', 'webp'];
    final cleanFileName = inputPath.isEmpty ? '' : inputPath.split('/').last;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: _pickInputFile,
          icon: const Icon(Icons.upload_file),
          label: Text(ar ? 'اختر ملف الفيديو أو الصوت' : 'Select Video or Audio File'),
        ),
        if (cleanFileName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              cleanFileName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: format,
          decoration: InputDecoration(labelText: ar ? 'صيغة الإخراج (Format)' : 'Output Format'),
          items: formats.map((f) => DropdownMenuItem(value: f, child: Text(f.toUpperCase()))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() => format = v);
              _refreshCommand();
            }
          },
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(mediaDetails.isEmpty ? (ar ? 'معلومات الملف ستظهر هنا...' : 'Media details...') : mediaDetails),
          ),
        ),
        if (thumbPath.isNotEmpty) ...[
          const SizedBox(height: 12),
          IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  color: Colors.black,
                  child: Image.file(File(thumbPath), fit: BoxFit.contain),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<String> _presetOptionsForCodec(String vc) {
    final low = vc.toLowerCase();
    if (low.contains('svtav1')) return ['', '4', '6', '8', '10', '12', '13'];
    if (low.contains('vpx') || low.contains('aom')) return ['', '1', '2', '4', '6', '7'];
    if (low == 'copy' || low.startsWith('none') || low.contains('mediacodec') || low.startsWith('prores')) return [''];
    return ['', 'ultrafast', 'superfast', 'veryfast', 'faster', 'fast', 'medium', 'slow', 'slower', 'veryslow'];
  }

  Widget _buildVideoTab() {
    final codecs = availableVideoCodecs;
    final vcLow = videoCodec.toLowerCase();
    final allowCrf = vcLow != 'copy' && !vcLow.startsWith('prores') && !vcLow.startsWith('none');
    final allowHighChroma = !vcLow.contains('svtav1') && !vcLow.contains('mediacodec');
    final allow10Bit = !vcLow.contains('h264_mediacodec') && !vcLow.contains('libvpx');

    final qItems = <MapEntry<String, String>>[
      MapEntry('', ar ? 'افتراضي (Default)' : 'Default'),
      MapEntry('16', ar ? '16 - جودة فائقة' : '16 - Visually Lossless'),
      MapEntry('20', ar ? '20 - جودة عالية جداً' : '20 - High Quality'),
      MapEntry('22', ar ? '22 - موصى به' : '22 - Recommended'),
      MapEntry('24', ar ? '24 - متوازن' : '24 - Balanced'),
      MapEntry('28', ar ? '28 - مضغوط' : '28 - Compact'),
      MapEntry('32', ar ? '32 - حجم صغير' : '32 - Small Size'),
      MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
    ];
    final brItems = <MapEntry<String, String>>[
      MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
      const MapEntry('2000k', '2 Mbps (2000k)'),
      const MapEntry('4000k', '4 Mbps (4000k)'),
      const MapEntry('6000k', '6 Mbps (6000k)'),
      const MapEntry('8000k', '8 Mbps (8000k - HD)'),
      const MapEntry('12000k', '12 Mbps (12000k - FullHD)'),
      const MapEntry('20000k', '20 Mbps (20000k - 4K)'),
      MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
    ];
    final pOpts = _presetOptionsForCodec(videoCodec);
    final hasPresets = pOpts.length > 1;
    if (!pOpts.contains(preset)) preset = '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: videoCodec,
          decoration: InputDecoration(labelText: ar ? 'ترميز الفيديو (-c:v)' : 'Video Codec (-c:v)'),
          items: codecs.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() {
                videoCodec = v;
                preset = '';
                if (v == 'copy' || v.startsWith('prores')) {
                  crf = '';
                  crfPreset = '';
                  customCrf = false;
                }
              });
              _refreshCommand();
            }
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: allowCrf ? crfPreset : '',
          decoration: InputDecoration(
            labelText: allowCrf ? (ar ? 'معامل الجودة (CRF / CQ)' : 'Quality Factor') : (ar ? 'معامل الجودة (غير متاح لهذا الترميز)' : 'Quality (N/A)'),
          ),
          items: qItems.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
          onChanged: allowCrf ? (v) {
            if (v != null) {
              setState(() { crfPreset = v; customCrf = v == 'custom'; if (!customCrf) crf = v; });
              _refreshCommand();
            }
          } : null,
        ),
        if (allowCrf && customCrf) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: crf,
            decoration: InputDecoration(labelText: ar ? 'أدخل رقم الجودة المخصص' : 'Custom Quality Value'),
            keyboardType: TextInputType.number,
            onChanged: (v) { crf = v; _refreshCommand(); },
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: vBitratePreset,
          decoration: InputDecoration(labelText: ar ? 'معدل البت (-b:v — مهم لكرت الشاشة)' : 'Video Bitrate (-b:v)'),
          items: brItems.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() { vBitratePreset = v; customVBitrate = v == 'custom'; if (!customVBitrate) vBitrate = v; });
              _refreshCommand();
            }
          },
        ),
        if (customVBitrate) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: vBitrate,
            decoration: InputDecoration(labelText: ar ? 'أدخل معدل البت (مثال: 10000k)' : 'Custom Bitrate'),
            onChanged: (v) { vBitrate = v; _refreshCommand(); },
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: preset,
          decoration: InputDecoration(labelText: hasPresets ? (ar ? 'سرعة الضغط (-preset)' : 'Speed') : (ar ? 'السرعة (غير متاحة لهذا الترميز)' : 'Speed (N/A)')),
          items: pOpts.map((p) => DropdownMenuItem(value: p, child: Text(p.isEmpty ? (ar ? 'افتراضي' : 'Default') : p))).toList(),
          onChanged: hasPresets ? (v) { if (v != null) { setState(() => preset = v); _refreshCommand(); } } : null,
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              value: bitDepth,
              decoration: InputDecoration(labelText: ar ? 'عمق الألوان' : 'Color Depth'),
              items: [
                const DropdownMenuItem(value: '8', child: Text('8-bit')),
                DropdownMenuItem(
                  value: '10',
                  enabled: allow10Bit,
                  child: Text(allow10Bit ? '10-bit (HDR/Pro)' : (ar ? '10-bit (غير مدعوم)' : '10-bit (N/A)'), style: TextStyle(color: allow10Bit ? null : Colors.grey)),
                ),
              ],
              onChanged: (v) { if (v != null && (v != '10' || allow10Bit)) { setState(() => bitDepth = v); _refreshCommand(); } },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: chroma,
              decoration: InputDecoration(labelText: ar ? 'تنسيق البكسل' : 'Chroma'),
              items: [
                const DropdownMenuItem(value: '420', child: Text('4:2:0')),
                DropdownMenuItem(
                  value: '422',
                  enabled: allowHighChroma,
                  child: Text(allowHighChroma ? '4:2:2' : (ar ? '4:2:2 (غير مدعوم)' : '4:2:2 (N/A)'), style: TextStyle(color: allowHighChroma ? null : Colors.grey)),
                ),
                DropdownMenuItem(
                  value: '444',
                  enabled: allowHighChroma,
                  child: Text(allowHighChroma ? '4:4:4' : (ar ? '4:4:4 (غير مدعوم)' : '4:4:4 (N/A)'), style: TextStyle(color: allowHighChroma ? null : Colors.grey)),
                ),
              ],
              onChanged: (v) { if (v != null && (v == '420' || allowHighChroma)) { setState(() => chroma = v); _refreshCommand(); } },
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(decoration: InputDecoration(labelText: ar ? 'بداية القص (-ss)' : 'Trim Start', hintText: '00:00:10'), onChanged: (v) { trimStart = v; _refreshCommand(); })),
          const SizedBox(width: 12),
          Expanded(child: TextFormField(decoration: InputDecoration(labelText: ar ? 'نهاية القص (-to)' : 'Trim End', hintText: '00:01:00'), onChanged: (v) { trimEnd = v; _refreshCommand(); })),
        ]),
      ],
    );
  }

  Widget _buildAudioTab() {
    const aCodecs = ['copy', 'aac', 'libopus', 'eac3', 'ac3', 'flac', 'libmp3lame', 'pcm_s16le', 'none'];
    final aBrItems = <MapEntry<String, String>>[
      MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
      const MapEntry('96k', '96 kbps'),
      const MapEntry('128k', '128 kbps'),
      MapEntry('192k', ar ? '192 kbps (موصى به)' : '192 kbps (Recommended)'),
      const MapEntry('256k', '256 kbps'),
      const MapEntry('320k', '320 kbps'),
      MapEntry('448k', ar ? '448 kbps (5.1 صوت محيطي)' : '448 kbps (5.1 Surround)'),
      MapEntry('640k', ar ? '640 kbps (5.1 / 7.1 عالي)' : '640 kbps (5.1 / 7.1 High)'),
      MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: audioCodec,
          decoration: InputDecoration(labelText: ar ? 'ترميز الصوت (-c:a)' : 'Audio Codec'),
          items: aCodecs.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) { if (v != null) { setState(() => audioCodec = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: audioChannels,
          decoration: InputDecoration(labelText: ar ? 'القنوات الصوتية' : 'Audio Channels'),
          items: [
            DropdownMenuItem(value: '', child: Text(ar ? 'الأصلية' : 'Original')),
            const DropdownMenuItem(value: '1', child: Text('Mono (1.0)')),
            const DropdownMenuItem(value: '2', child: Text('Stereo (2.0)')),
            const DropdownMenuItem(value: '6', child: Text('5.1 Surround')),
            const DropdownMenuItem(value: '6.1', child: Text('6.1 Surround')),
            const DropdownMenuItem(value: '8', child: Text('7.1 Surround')),
          ],
          onChanged: (v) { if (v != null) { setState(() => audioChannels = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: audioBitratePreset,
          decoration: InputDecoration(labelText: ar ? 'معدل بت الصوت (-b:a)' : 'Audio Bitrate (-b:a)'),
          items: aBrItems.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() { audioBitratePreset = v; customAudioBitrate = v == 'custom'; if (!customAudioBitrate) audioBitrate = v; });
              _refreshCommand();
            }
          },
        ),
        if (customAudioBitrate) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: audioBitrate,
            decoration: InputDecoration(labelText: ar ? 'أدخل معدل بت الصوت (مثال: 640k)' : 'Custom Audio Bitrate'),
            onChanged: (v) { audioBitrate = v; _refreshCommand(); },
          ),
        ],
        SwitchListTile(title: Text(ar ? 'تطبيع مستوى الصوت (loudnorm)' : 'Loudness Normalization'), value: loudnorm, onChanged: (v) { setState(() => loudnorm = v); _refreshCommand(); }),
      ],
    );
  }

  Widget _buildSubtitlesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final res = await FilePicker.platform.pickFiles(type: FileType.any, allowCompression: false);
            if (res != null && res.files.single.path != null) {
              setState(() { subPath = res.files.single.path!; if (subMode == 0) subMode = 2; });
              _refreshCommand();
            }
          },
          icon: const Icon(Icons.subtitles),
          label: Text(subPath.isEmpty ? (ar ? 'اختر ملف ترجمة (.srt / .ass)' : 'Select Subtitle') : subPath.split('/').last),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          value: subMode,
          decoration: InputDecoration(labelText: ar ? 'وضع الترجمة' : 'Subtitle Mode'),
          items: [
            DropdownMenuItem(value: 0, child: Text(ar ? 'بدون ترجمة خارجية' : 'No external subtitle')),
            DropdownMenuItem(value: 1, child: Text(ar ? 'حرق الترجمة (Hardsub)' : 'Burn-in (Hardsub)')),
            DropdownMenuItem(value: 2, child: Text(ar ? 'مسار منفصل (Softsub)' : 'Soft Subtitle (Softsub)')),
          ],
          onChanged: (v) { if (v != null) { setState(() => subMode = v); _refreshCommand(); } },
        ),
      ],
    );
  }

  Widget _buildFiltersTab() {
    final presets = <String, String>{
      if (ar) 'تحويل إلى HDR10 القياسي (BT.2020 PQ)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100'
      else 'Convert to HDR10 (BT.2020 PQ)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100',
      if (ar) 'تحويل HDR إلى SDR طبيعي': 'zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable,zscale=p=bt709:t=bt709:m=bt709:r=tv'
      else 'HDR to Natural SDR': 'zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable,zscale=p=bt709:t=bt709:m=bt709:r=tv',
      '1080p Full HD (Lanczos)': 'scale=1920:-2:flags=lanczos',
      '720p HD (Lanczos)': 'scale=1280:-2:flags=lanczos',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          decoration: InputDecoration(labelText: ar ? 'قوالب الفلاتر السريعة' : 'Quick Filter Presets'),
          items: presets.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: (v) { if (v != null) { setState(() => vfChain = vfChain.isEmpty ? v : '$vfChain,$v'); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: ValueKey(vfChain),
          initialValue: vfChain,
          decoration: InputDecoration(labelText: ar ? 'سلسلة فلاتر الفيديو (-vf)' : 'Video Filter Chain (-vf)'),
          onChanged: (v) { vfChain = v; _refreshCommand(); },
        ),
      ],
    );
  }

  Future<void> _prepareImageCommand() async {
    if (inputPath.isEmpty) return;
    Directory dir = Platform.isAndroid
        ? Directory('/storage/emulated/0/Download/FFmpegStudio')
        : await getApplicationDocumentsDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);
    final base = inputPath.split('/').last.replaceAll(RegExp(r'\.[^.]+\$'), '');
    final out = '${dir.path}/${base}_studio.$imgFormat';
    String vArgs;
    if (imgFormat == 'webp') {
      vArgs = '-c:v libwebp -quality ${imgQuality.toInt()}';
    } else if (imgFormat == 'avif') {
      final crfVal = (63 - (imgQuality * 0.5)).round().clamp(12, 55);
      if (availableVideoCodecs.contains('libsvtav1')) {
        vArgs = '-c:v libsvtav1 -crf $crfVal -preset 6 -frames:v 1';
      } else {
        vArgs = '-c:v libaom-av1 -crf $crfVal -still-picture 1';
      }
    } else if (imgFormat == 'jpg') {
      final qVal = (31 - (imgQuality * 0.29)).round().clamp(2, 31);
      vArgs = '-c:v mjpeg -q:v $qVal';
    } else {
      vArgs = '-c:v png';
    }
    setState(() {
      cmdCtrl.text = 'ffmpeg -y -i "$inputPath" $vArgs "$out"';
      statusText = ar ? 'جاهز — اضغط بدء التحويل' : 'Ready — press Start';
    });
  }

  Widget _buildImagesTab() {
    final cleanImgName = inputPath.isEmpty ? '' : inputPath.split('/').last;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () async {
            final res = await FilePicker.platform.pickFiles(type: FileType.image, allowCompression: false);
            if (res != null && res.files.single.path != null) {
              setState(() => inputPath = res.files.single.path!);
              await _prepareImageCommand();
            }
          },
          icon: const Icon(Icons.image_search),
          label: Text(ar ? 'اختر صورة' : 'Select Image'),
        ),
        if (cleanImgName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(child: Text(cleanImgName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
        ],
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: imgFormat,
          decoration: InputDecoration(labelText: ar ? 'صيغة الصورة' : 'Image Format'),
          items: const [
            DropdownMenuItem(value: 'webp', child: Text('WebP')),
            DropdownMenuItem(value: 'avif', child: Text('AVIF (ضغط حديث فائق)')),
            DropdownMenuItem(value: 'jpg', child: Text('JPEG (JPG)')),
            DropdownMenuItem(value: 'png', child: Text('PNG (بدون فقدان)')),
          ],
          onChanged: (v) async {
            if (v != null) {
              setState(() => imgFormat = v);
              await _prepareImageCommand();
            }
          },
        ),
        const SizedBox(height: 16),
        Text('${ar ? "جودة الصورة" : "Image Quality"}: ${imgQuality.toInt()}%'),
        Slider(
          value: imgQuality,
          min: 10,
          max: 100,
          divisions: 18,
          label: '${imgQuality.toInt()}%',
          onChanged: (v) async {
            setState(() => imgQuality = v);
            await _prepareImageCommand();
          },
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.25)))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (warnings.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(warnings.join('\n'), style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16, color: Colors.orangeAccent),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => setState(() => warnings = []),
                    ),
                  ],
                ),
              ),
            Row(children: [
              Expanded(child: TextField(controller: cmdCtrl, style: const TextStyle(fontFamily: 'monospace', fontSize: 12), decoration: InputDecoration(isDense: true, labelText: ar ? 'الأمر النهائي' : 'Final Command', border: const OutlineInputBorder()))),
              IconButton(icon: const Icon(Icons.copy), onPressed: () => Clipboard.setData(ClipboardData(text: cmdCtrl.text))),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Row(children: [
              FilledButton.icon(onPressed: isRunning ? null : _startEncoding, icon: const Icon(Icons.play_arrow), label: Text(ar ? 'بدء التحويل' : 'Start')),
              const SizedBox(width: 8),
              OutlinedButton.icon(onPressed: isRunning ? _stopEncoding : null, icon: const Icon(Icons.stop), label: Text(ar ? 'إيقاف' : 'Stop')),
              const Spacer(),
              Flexible(child: Text(statusText, overflow: TextOverflow.ellipsis)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;
  const _KeepAliveTab({required this.child});
  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
