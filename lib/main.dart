import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'rust_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  RustCoreBridge.init();
  runApp(const FfmpegStudioApp());
}


class _StyledDropdown<T> extends StatelessWidget {
  final T value;
  final String? labelText;
  final InputDecoration? decoration;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  const _StyledDropdown({
    super.key,
    required this.value,
    this.labelText,
    this.decoration,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        return DropdownMenu<T>(
          width: constraints.maxWidth,
          initialSelection: value,
          enabled: onChanged != null,
          label: Text(labelText ?? decoration?.labelText ?? '', overflow: TextOverflow.ellipsis),
          menuHeight: 280,
          requestFocusOnTap: false,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: isDark ? const Color(0xFF181820) : Colors.grey.shade100,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
            ),
          ),
          menuStyle: MenuStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            elevation: const WidgetStatePropertyAll(6),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
            backgroundColor: WidgetStatePropertyAll(
              isDark ? const Color(0xFF1E1E28) : Colors.white,
            ),
          ),
          dropdownMenuEntries: items.map((item) {
            String label = '';
            if (item.child is Text) {
              label = (item.child as Text).data ?? '';
            }
            return DropdownMenuEntry<T>(
              value: item.value as T,
              label: label,
              enabled: item.enabled,
              style: MenuItemButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            );
          }).toList(),
          onSelected: onChanged,
        );
      },
    );
  }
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
  String videoCodec = 'copy';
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
  int subMode = 2;
  List<String> audioTracks = [];
  Set<int> selectedAudioTracks = {};
  bool showAudioTracksPanel = false;
  bool showSubTracksDropdown = false;
  bool audioSelectSpecificMode = false;
  List<String> subTracks = [];
  String embeddedSubMode = 'default';
  int embeddedSubIndex = 0;
  Set<int> selectedSubTracks = {};
  String subSize = '';
  String subColor = '';
  String subDelay = '';
  String subLang = 'ara';
  String vfChain = '';
  final TextEditingController vfCtrl = TextEditingController();
  bool useVulkanFilters = true;
  Set<String> supportedFilters = {};
  bool autoAspectScale = true;
  String afChain = '';
  String extraGlobal = '';
  String extraVideo = '';
  String imgFormat = 'avif';
  double imgQuality = 85;
  String decompCodec = '';
  bool showDecompPanel = false;
  int extractTotalFrames = 0;
  int imgToolMode = 0;
  String extractVideoPath = '';
  String extractFpsMode = 'all';
  String extractImgFmt = 'jpg';
  List<String> mergeImgPaths = [];
  String mergeAudioPath = '';
  String mergeFpsPreset = '24';
  String mergeFps = '24';
  bool customMergeFps = false;
  String mergeCodec = 'hevc_mediacodec';
  final cmdCtrl = TextEditingController();
  List<String> warnings = [];
  bool isRunning = false;
  bool _cancelRequested = false;
  Process? _activeProcess;
  int _runGen = 0;
  double progress = 0.0;
  double mediaDurationSec = 0.0;
  String statusText = '';
  int _resetKey = 0;
  String _lastFullLog = '';

  bool get ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cleanTempCache(keepThumb: false);
    _requestStoragePermissions();
    _detectAvailableEncoders();
    statusText = '';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _cleanTempCache(keepThumb: false);
    }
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
      await [Permission.videos, Permission.photos, Permission.audio, Permission.storage].request();
    } catch (_) {}
  }

  Future<void> _cleanTempCache({bool keepThumb = true}) async {
    if (keepThumb) return;
    final dirs = <Directory>[];
    try { dirs.add(await getTemporaryDirectory()); } catch (_) {}
    try { dirs.add(await getApplicationCacheDirectory()); } catch (_) {}
    for (final d in dirs) {
      try {
        if (await d.exists()) {
          await for (final entity in d.list()) {
            try { await entity.delete(recursive: true); } catch (_) {}
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _detectAvailableEncoders() async {
    final fSet = <String>{'scale', 'cas', 'zscale', 'hqdn3d', 'bwdif'};
    final found = <String>[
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
      'libaom-av1',
      'none',
    ];
    final bin = await _findEmbeddedFfmpegBin();
    if (bin != null) {
      try {
        final eRes = await Process.run(bin, ['-hide_banner', '-encoders'], environment: {'LD_LIBRARY_PATH': File(bin).parent.path});
        final eOut = '${eRes.stdout}\n${eRes.stderr}';
        for (final vc in ['av1_vulkan', 'hevc_vulkan', 'h264_vulkan']) {
          if (eOut.contains(vc) && !found.contains('$vc (Vulkan)')) {
            found.insert(1, '$vc (Vulkan)');
          }
        }
      } catch (_) {}
      try {
        final r = await Process.run(bin, ['-hide_banner', '-filters'], environment: {'LD_LIBRARY_PATH': File(bin).parent.path});
        final fOut = '${r.stdout}\n${r.stderr}';
        for (final fname in ['scale_vulkan', 'nlmeans_vulkan', 'gblur_vulkan', 'cas', 'zscale', 'hqdn3d', 'bwdif']) {
          if (fOut.contains(fname)) fSet.add(fname);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      supportedFilters = fSet;
      availableVideoCodecs = found;
    });
  }

  void _resetAllFields() {
    if (!mounted) return;
    _cleanTempCache(keepThumb: false);
    setState(() {
      inputPath = '';
      thumbPath = '';
      mediaDetails = '';
      format = 'mkv';
      videoCodec = 'copy';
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
      subMode = 2;
      audioTracks = [];
      selectedAudioTracks = {};
      showAudioTracksPanel = false;
      audioSelectSpecificMode = false;
      subTracks = [];
      selectedSubTracks = {};
      showSubTracksDropdown = false;
      embeddedSubMode = 'default';
      embeddedSubIndex = 0;
      isRunning = false;
      subSize = '';
      subColor = '';
      subDelay = '';
      subLang = 'ara';
      vfChain = '';
      vfCtrl.clear();
      decompCodec = '';
      showDecompPanel = false;
      afChain = '';
      extraGlobal = '';
      extraVideo = '';
      imgFormat = 'avif';
      imgQuality = 85;
      _lastFullLog = '';
      _resetKey++;
      cmdCtrl.clear();
      warnings = [];
      progress = 0.0;
      mediaDurationSec = 0.0;
      statusText = '';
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
    if (vc.contains('h264_mediacodec') || vc.contains('av1_mediacodec')) {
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
    if (vfChain.contains("smpte2084") && !vfChain.contains("tonemap") && bitDepth != "10") {
      w.add(ar
          ? "⚠️ فلتر HDR10 يتطلب اختيار عمق الألوان 10-bit من تبويب الفيديو لضمان دقة الألوان."
          : "⚠️ HDR10 filter requires 10-bit color depth in the Video tab for accurate colors.");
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
      'selected_audio_tracks': (selectedAudioTracks.toList()..sort()),
      'embedded_sub_mode': embeddedSubMode,
      'embedded_sub_index': embeddedSubIndex,
      'selected_sub_tracks': (selectedSubTracks.toList()..sort()),
      'vf_chain': vfChain,
      'af_chain': afChain,
      'extra_global_args': extraGlobal,
      'is_arabic': ar,
    });
    String finalCmd = res.preview;
    final extraWarns = <String>[];
    final usesVkFilter = finalCmd.contains('_vulkan');
    final usesVkCodec = videoCodec.toLowerCase().contains('_vulkan') && decompCodec.isEmpty;
    if (usesVkFilter || usesVkCodec) {
      finalCmd = finalCmd.replaceFirst('ffmpeg -y ', 'ffmpeg -y -init_hw_device vulkan=vk:0 -filter_hw_device vk ');
      if (usesVkCodec) {
        extraWarns.add(ar
            ? '⚠️ ترميز الفيديو عبر Vulkan قد لا يكون مدعوماً في تعريف هاتفك؛ إذا فشل اختر MediaCodec (GPU) أو ترميز المعالج.'
            : '⚠️ Vulkan video encoding may not be supported by your phone GPU driver; use MediaCodec (GPU) or CPU if it fails.');
      }
      if (finalCmd.contains('_mediacodec')) {
        extraWarns.add(ar
            ? '⚠️ فلاتر Vulkan تعمل مع ترميزات المعالج أو Vulkan فقط ولا تعمل مع MediaCodec.'
            : '⚠️ Vulkan filters require CPU or Vulkan encoders, not MediaCodec.');
      }
    }
    setState(() {
      cmdCtrl.text = finalCmd;
      warnings = [...hwWarns, ...res.warnings, ...extraWarns];
    });
  }

  Future<void> _pickInputFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, allowCompression: false);
    if (res != null && res.files.single.path != null) {
      final path = res.files.single.path!;
      setState(() {
        inputPath = path;
        thumbPath = '';
          isRunning = false;
        progress = 0.0;
        statusText = '';
        mediaDetails = ar ? '⏳ جاري قراءة معلومات الملف...' : '⏳ Probing media info...';
      });
      await _refreshCommand();

      final double szMb = (await File(path).length()) / 1048576.0;
      final binPath = await _findEmbeddedFfmpegBin();
      if (binPath != null) {
        (() async {
          try {
            final res = await Process.run(binPath, ['-hide_banner', '-probesize', '50M', '-analyzeduration', '50M', '-i', path], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
            final pOut = '${res.stdout}\n${res.stderr}';
            final bool hasVideo = pOut.contains('Video:');
            double dur = 0.0;
            final durMatch = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
            if (durMatch != null) {
              dur = (int.parse(durMatch.group(1)!) * 3600) +
                  (int.parse(durMatch.group(2)!) * 60) +
                  (double.tryParse(durMatch.group(3)!) ?? 0.0);
            }
            final streamLines = <String>[];
            final foundAudio = <String>[];
            final foundSubs = <String>[];
            for (final rawLine in pOut.split('\n')) {
              final tLine = rawLine.trim();
              if (tLine.startsWith('Stream #')) {
                if (tLine.contains(': Audio:')) {
                  final info = tLine.split(': Audio:').last.trim();
                  final mTag = RegExp(r'\(([^)]+)\)').firstMatch(tLine.split(': Audio:').first);
                  foundAudio.add('#${foundAudio.length + 1} ${mTag != null ? "[${mTag.group(1)}] " : ""}$info');
                  streamLines.add('🎵 Audio: $info');
                } else if (tLine.contains(': Subtitle:')) {
                  final info = tLine.split(': Subtitle:').last.trim();
                  final mTag = RegExp(r'\(([^)]+)\)').firstMatch(tLine.split(': Subtitle:').first);
                  foundSubs.add('#${foundSubs.length + 1} ${mTag != null ? "[${mTag.group(1)}] " : ""}$info');
                  streamLines.add('💬 Subtitle: $info');
                } else if (tLine.contains(': Video:')) {
                  streamLines.add('🎬 Video: ${tLine.split(': Video:').last.trim()}');
                }
              }
            }
            final defSub = foundSubs.indexWhere((e) => e.toLowerCase().contains('(default)'));
            if (!mounted) return;
            setState(() {
              audioTracks = foundAudio;
              selectedAudioTracks = foundAudio.isNotEmpty ? {0} : {};
              subTracks = foundSubs;
              selectedSubTracks = foundSubs.isNotEmpty ? {defSub >= 0 ? defSub : 0} : {};
              showSubTracksDropdown = foundSubs.isNotEmpty;
              embeddedSubMode = 'default';
              embeddedSubIndex = defSub >= 0 ? defSub : 0;
              mediaDurationSec = dur;
              mediaDetails = [
                '${ar ? "الحجم" : "Size"}: ${szMb.toStringAsFixed(1)} MB | ${ar ? "المدة" : "Duration"}: ${(dur ~/ 60).toString().padLeft(2, '0')}:${(dur.toInt() % 60).toString().padLeft(2, '0')}',
                ...streamLines,
              ].join('\n');
            });
            await _refreshCommand();
            if (hasVideo) {
              final tmp = await getTemporaryDirectory();
              final outThumb = '${tmp.path}/preview_${DateTime.now().millisecondsSinceEpoch}.jpg';
              final seekSec = dur > 4 ? (dur * 0.25).toStringAsFixed(1) : '0';
              await Process.run(binPath, ['-y', '-ss', seekSec, '-i', path, '-frames:v', '1', '-q:v', '4', outThumb], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
              if (await File(outThumb).exists() && mounted) {
                setState(() => thumbPath = outThumb);
              }
            }
          } catch (_) {}
        })();
      }
    }
  }

  void _showErrorDialog(String details, {bool isFullLog = false}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(isFullLog ? Icons.terminal : Icons.error_outline, color: isFullLog ? Colors.blueAccent : Colors.redAccent, size: 36),
        title: Text(isFullLog ? (ar ? 'سجل FFmpeg الكامل' : 'Full FFmpeg Log') : (ar ? 'خطأ في المعالجة' : 'Encoding Error')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              details.trim().isEmpty ? (ar ? 'لا توجد سجلات متاحة حالياً.' : 'No logs available.') : details.trim(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          if (!isFullLog && _lastFullLog.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _showErrorDialog(_lastFullLog, isFullLog: true);
              },
              child: Text(ar ? 'السجل الكامل' : 'Full Log'),
            ),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: details));
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.copy),
            label: Text(ar ? 'نسخ' : 'Copy'),
          ),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ar ? 'إغلاق' : 'Close')),
        ],
      ),
    );
  }

  Future<String?> _findEmbeddedFfmpegBin() async {
    if (!Platform.isAndroid) return null;
    try {
      const ch = MethodChannel('ffmpeg_studio/native');
      final dir = await ch.invokeMethod<String>('getNativeLibDir');
      if (dir != null && dir.isNotEmpty) {
        final bin = File('$dir/libffmpeg_exec.so');
        if (await bin.exists()) return bin.path;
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
        if (c == qChar) { inQ = false; } else { buf.write(c); }
      } else if (c == '"' || c == "'") {
        inQ = true;
        qChar = c;
      } else if (c.trim().isEmpty) {
        if (buf.isNotEmpty) { args.add(buf.toString()); buf.clear(); }
      } else {
        buf.write(c);
      }
    }
    if (buf.isNotEmpty) args.add(buf.toString());
    return args;
  }

  String _extractSmartError(String fullLog) {
    final lines = fullLog.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final errLines = lines.where((l) {
      final low = l.toLowerCase();
      return low.contains('error') || low.contains('invalid') || low.contains('failed') || low.contains('cannot') || low.contains('not supported') || low.contains('unknown');
    }).toList();
    if (errLines.isNotEmpty) {
      return errLines.length > 10 ? errLines.sublist(errLines.length - 10).join('\n') : errLines.join('\n');
    }
    return lines.length > 12 ? lines.sublist(lines.length - 12).join('\n') : lines.join('\n');
  }

  Future<void> _scanMediaFile(String cmdStr) async {
    if (!Platform.isAndroid) return;
    try {
      final args = _splitArgs(cmdStr);
      if (args.isNotEmpty) {
        const ch = MethodChannel('ffmpeg_studio/native');
        await ch.invokeMethod('scanFile', {'path': args.last});
      }
    } catch (_) {}
  }

  Future<void> _startEncoding() async {
    final raw = cmdCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => statusText = ar ? '⚠️ اختر ملف مصدر أولاً!' : '⚠️ Select a source file first!');
      return;
    }
    final binPath = await _findEmbeddedFfmpegBin();
    if (binPath == null) {
      setState(() => statusText = ar ? '❌ محرك FFmpeg غير موجود!' : '❌ FFmpeg binary not found!');
      return;
    }
    final cmd = raw.startsWith('ffmpeg ') ? raw.substring(7) : raw;
    final int myGen = ++_runGen;
    setState(() {
      isRunning = true;
      _cancelRequested = false;
      progress = 0.0;
      statusText = '0.0%';
    });

    final logLines = <String>[];
    final logBuf = StringBuffer();
    final baseArgs = _splitArgs(cmd);
    final runArgs = baseArgs.isNotEmpty && baseArgs.first == '-y'
        ? ['-y', '-stats_period', '0.5', '-progress', 'pipe:1', ...baseArgs.sublist(1)]
        : ['-stats_period', '0.5', '-progress', 'pipe:1', ...baseArgs];
    final proc = await Process.start(binPath, runArgs, environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
    _activeProcess = proc;

    String curFps = '', curSpeed = '';
    double targetRatio = 0.0, displayRatio = 0.0, estSpeedRatio = 0.0;
    bool finished = false, hasRealStats = false;
    final startMs = DateTime.now().millisecondsSinceEpoch;
    int totalInputBytes = 0, baseReadBytes = -1;
    try { if (inputPath.isNotEmpty && await File(inputPath).exists()) totalInputBytes = await File(inputPath).length(); } catch (_) {}

    void updateUi() {
      if (finished || !mounted || myGen != _runGen || _cancelRequested) return;
      final parts = <String>['${(displayRatio * 100).toStringAsFixed(1)}%'];
      if (curFps.isNotEmpty) parts.add(curFps);
      if (curSpeed.isNotEmpty) parts.add(curSpeed);
      setState(() { progress = displayRatio; statusText = parts.join(' • '); });
    }

    void parseStats(String text) {
      if (finished) return;
      final fpsM = RegExp(r'fps=\s*([\d.]+)').allMatches(text).toList();
      if (fpsM.isNotEmpty) {
        final fVal = double.tryParse(fpsM.last.group(1)!) ?? 0;
        if (fVal > 0) curFps = '${fVal.toStringAsFixed(0)} fps';
      }
      final spdM = RegExp(r'speed=\s*([\d.]+)x').allMatches(text).toList();
      if (spdM.isNotEmpty) {
        final sVal = double.tryParse(spdM.last.group(1)!) ?? 0;
        if (sVal > 0) curSpeed = '${sVal.toStringAsFixed(2)}x';
      }
      if (cmd.contains('_frames/frame_')) {
        final frmM = RegExp(r'frame=\s*(\d+)').allMatches(text).toList();
        if (frmM.isNotEmpty) {
          final cf = int.tryParse(frmM.last.group(1)!) ?? 0;
          if (cf > 0 && extractTotalFrames > 0) {
            hasRealStats = true;
            targetRatio = (cf / extractTotalFrames).clamp(0.0, 0.999);
            displayRatio = targetRatio;
            if (mounted && !_cancelRequested && myGen == _runGen) {
              setState(() {
                progress = displayRatio;
                statusText = ar ? '$cf / $extractTotalFrames فريم' : '$cf / $extractTotalFrames frames';
              });
            }
            return;
          }
        }
      }
      double sec = 0.0;
      final usM = RegExp(r'out_time_(?:us|ms)=(\d+)').allMatches(text).toList();
      if (usM.isNotEmpty) {
        sec = (int.tryParse(usM.last.group(1)!) ?? 0) / 1000000.0;
      } else {
        final tM = RegExp(r'time=(\d+):(\d+):(\d+(?:\.\d+)?)').allMatches(text).toList();
        if (tM.isNotEmpty) {
          final l = tM.last;
          sec = (int.parse(l.group(1)!) * 3600) + (int.parse(l.group(2)!) * 60) + (double.tryParse(l.group(3)!) ?? 0.0);
        }
      }
      if (sec > 0 && mediaDurationSec > 0) {
        hasRealStats = true;
        targetRatio = (sec / mediaDurationSec).clamp(0.0, 0.999);
        final elapsedSec = ((DateTime.now().millisecondsSinceEpoch - startMs) / 1000.0).clamp(0.5, 999999.0);
        final spd = sec / elapsedSec;
        if (spd > 0) {
          estSpeedRatio = spd / mediaDurationSec;
          if (curSpeed.isEmpty) curSpeed = '${spd.toStringAsFixed(2)}x';
        }
      }
    }

    proc.stdout.transform(const SystemEncoding().decoder).listen((chunk) {
      if (finished || !mounted || myGen != _runGen || _cancelRequested) return;
      parseStats(chunk);
    });

    () async {
      while (!finished && mounted && !_cancelRequested && myGen == _runGen) {
        await Future.delayed(const Duration(milliseconds: 300));
        if (finished || !mounted || _cancelRequested || myGen != _runGen) break;
        if (!hasRealStats) {
          try {
            if (totalInputBytes > 0) {
              final ioFile = File('/proc/${proc.pid}/io');
              if (await ioFile.exists()) {
                final rM = RegExp(r'read_bytes:\s*(\d+)').firstMatch(await ioFile.readAsString());
                if (rM != null) {
                  final rb = int.tryParse(rM.group(1)!) ?? 0;
                  if (baseReadBytes < 0) baseReadBytes = rb;
                  else if (rb > baseReadBytes) {
                    final effTotal = (totalInputBytes - baseReadBytes).clamp(1, totalInputBytes);
                    targetRatio = ((rb - baseReadBytes) / effTotal).clamp(0.0, 0.95);
                  }
                }
              }
            }
          } catch (_) {}
          if (targetRatio > displayRatio) displayRatio += (targetRatio - displayRatio) * 0.25;
        } else {
          if (displayRatio < targetRatio) {
            displayRatio += ((targetRatio - displayRatio) * 0.22).clamp(0.0005, 0.015);
          } else if (estSpeedRatio > 0 && displayRatio < (targetRatio + 0.06).clamp(0.0, 0.99)) {
            displayRatio = (displayRatio + estSpeedRatio * 0.3).clamp(0.0, 0.99);
          }
        }
        if (displayRatio > 0) updateUi();
      }
    }();

    proc.stderr.transform(const SystemEncoding().decoder).listen((chunk) {
      for (final l in chunk.split(RegExp(r'[\r\n]+'))) {
        if (l.trim().isEmpty) continue;
        logLines.add(l);
        if (logLines.length > 150) logLines.removeAt(0);
      }
      logBuf..clear()..write(logLines.join('\n'));
      if (!finished && mounted && myGen == _runGen && !_cancelRequested) parseStats(chunk);
    });

    final code = await proc.exitCode;
    finished = true;
    _activeProcess = null;
    await _cleanTempCache(keepThumb: true);
    if (!mounted || myGen != _runGen) return;
    setState(() {
      isRunning = false;
      if (_cancelRequested) {
        statusText = ar ? '⏹️ تم إيقاف التحويل.' : '⏹️ Encoding stopped.';
      } else if (code == 0) {
        _lastFullLog = logBuf.toString();
        _scanMediaFile(cmd);
        progress = 1.0;
        statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!';
      } else {
        statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.';
        _lastFullLog = logBuf.toString();
        _showErrorDialog(_extractSmartError(_lastFullLog));
      }
    });
  }

  Future<void> _stopEncoding() async {
    _cancelRequested = true;
    if (_activeProcess != null) {
      try {
        _activeProcess!.stdin.writeln('q');
        await _activeProcess!.stdin.flush();
      } catch (_) {}
      Future.delayed(const Duration(milliseconds: 400), () {
        try { _activeProcess?.kill(ProcessSignal.sigkill); } catch (_) {}
      });
    }
    setState(() {
      isRunning = false;
      statusText = ar ? '⏹️ تم إيقاف التحويل.' : '⏹️ Encoding stopped.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        return DropdownMenu<T>(
          width: constraints.maxWidth,
          initialSelection: value,
          enabled: onChanged != null,
          label: Text(labelText ?? decoration?.labelText ?? '', overflow: TextOverflow.ellipsis),
          menuHeight: 280,
          requestFocusOnTap: false,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: isDark ? const Color(0xFF181820) : Colors.grey.shade100,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
            ),
          ),
          menuStyle: MenuStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            elevation: const WidgetStatePropertyAll(6),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
            backgroundColor: WidgetStatePropertyAll(
              isDark ? const Color(0xFF1E1E28) : Colors.white,
            ),
          ),
          dropdownMenuEntries: items.map((item) {
            String label = '';
            if (item.child is Text) {
              label = (item.child as Text).data ?? '';
            }
            return DropdownMenuEntry<T>(
              value: item.value as T,
              label: label,
              enabled: item.enabled,
              style: MenuItemButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            );
          }).toList(),
          onSelected: onChanged,
        );
      },
    );
  }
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
  String videoCodec = 'copy';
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
  int subMode = 2;
  List<String> audioTracks = [];
  Set<int> selectedAudioTracks = {};
  bool showAudioTracksPanel = false;
  bool showSubTracksDropdown = false;
  bool audioSelectSpecificMode = false;
  List<String> subTracks = [];
  String embeddedSubMode = 'default';
  int embeddedSubIndex = 0;
  Set<int> selectedSubTracks = {};
  String subSize = '';
  String subColor = '';
  String subDelay = '';
  String subLang = 'ara';
  String vfChain = '';
  final TextEditingController vfCtrl = TextEditingController();
  bool useVulkanFilters = true;
  Set<String> supportedFilters = {};
  bool autoAspectScale = true;
  String afChain = '';
  String extraGlobal = '';
  String extraVideo = '';
  String imgFormat = 'avif';
  double imgQuality = 85;
  String decompCodec = '';
  bool showDecompPanel = false;
  int extractTotalFrames = 0;
  int imgToolMode = 0;
  String extractVideoPath = '';
  String extractFpsMode = 'all';
  String extractImgFmt = 'jpg';
  List<String> mergeImgPaths = [];
  String mergeAudioPath = '';
  String mergeFpsPreset = '24';
  String mergeFps = '24';
  bool customMergeFps = false;
  String mergeCodec = 'hevc_mediacodec';
  final cmdCtrl = TextEditingController();
  List<String> warnings = [];
  bool isRunning = false;
  bool _cancelRequested = false;
  Process? _activeProcess;
  int _runGen = 0;
  double progress = 0.0;
  double mediaDurationSec = 0.0;
  String statusText = '';
  int _resetKey = 0;
  String _lastFullLog = '';

  bool get ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cleanTempCache(keepThumb: false);
    _requestStoragePermissions();
    _detectAvailableEncoders();
    statusText = '';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _cleanTempCache(keepThumb: false);
    }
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
      await [Permission.videos, Permission.photos, Permission.audio, Permission.storage].request();
    } catch (_) {}
  }

  Future<void> _cleanTempCache({bool keepThumb = true}) async {
    if (keepThumb) return;
    final dirs = <Directory>[];
    try { dirs.add(await getTemporaryDirectory()); } catch (_) {}
    try { dirs.add(await getApplicationCacheDirectory()); } catch (_) {}
    for (final d in dirs) {
      try {
        if (await d.exists()) {
          await for (final entity in d.list()) {
            try { await entity.delete(recursive: true); } catch (_) {}
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _detectAvailableEncoders() async {
    final fSet = <String>{'scale', 'cas', 'zscale', 'hqdn3d', 'bwdif'};
    final found = <String>[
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
      'libaom-av1',
      'none',
    ];
    final bin = await _findEmbeddedFfmpegBin();
    if (bin != null) {
      try {
        final eRes = await Process.run(bin, ['-hide_banner', '-encoders'], environment: {'LD_LIBRARY_PATH': File(bin).parent.path});
        final eOut = '${eRes.stdout}\n${eRes.stderr}';
        for (final vc in ['av1_vulkan', 'hevc_vulkan', 'h264_vulkan']) {
          if (eOut.contains(vc) && !found.contains('$vc (Vulkan)')) {
            found.insert(1, '$vc (Vulkan)');
          }
        }
      } catch (_) {}
      try {
        final r = await Process.run(bin, ['-hide_banner', '-filters'], environment: {'LD_LIBRARY_PATH': File(bin).parent.path});
        final fOut = '${r.stdout}\n${r.stderr}';
        for (final fname in ['scale_vulkan', 'nlmeans_vulkan', 'gblur_vulkan', 'cas', 'zscale', 'hqdn3d', 'bwdif']) {
          if (fOut.contains(fname)) fSet.add(fname);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      supportedFilters = fSet;
      availableVideoCodecs = found;
    });
  }

  void _resetAllFields() {
    if (!mounted) return;
    _cleanTempCache(keepThumb: false);
    setState(() {
      inputPath = '';
      thumbPath = '';
      mediaDetails = '';
      format = 'mkv';
      videoCodec = 'copy';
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
      subMode = 2;
      audioTracks = [];
      selectedAudioTracks = {};
      showAudioTracksPanel = false;
      audioSelectSpecificMode = false;
      subTracks = [];
      selectedSubTracks = {};
      showSubTracksDropdown = false;
      embeddedSubMode = 'default';
      embeddedSubIndex = 0;
      isRunning = false;
      subSize = '';
      subColor = '';
      subDelay = '';
      subLang = 'ara';
      vfChain = '';
      vfCtrl.clear();
      decompCodec = '';
      showDecompPanel = false;
      afChain = '';
      extraGlobal = '';
      extraVideo = '';
      imgFormat = 'avif';
      imgQuality = 85;
      _lastFullLog = '';
      _resetKey++;
      cmdCtrl.clear();
      warnings = [];
      progress = 0.0;
      mediaDurationSec = 0.0;
      statusText = '';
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
    if (vc.contains('h264_mediacodec') || vc.contains('av1_mediacodec')) {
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
    if (vfChain.contains("smpte2084") && !vfChain.contains("tonemap") && bitDepth != "10") {
      w.add(ar
          ? "⚠️ فلتر HDR10 يتطلب اختيار عمق الألوان 10-bit من تبويب الفيديو لضمان دقة الألوان."
          : "⚠️ HDR10 filter requires 10-bit color depth in the Video tab for accurate colors.");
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
      'selected_audio_tracks': (selectedAudioTracks.toList()..sort()),
      'embedded_sub_mode': embeddedSubMode,
      'embedded_sub_index': embeddedSubIndex,
      'selected_sub_tracks': (selectedSubTracks.toList()..sort()),
      'vf_chain': vfChain,
      'af_chain': afChain,
      'extra_global_args': extraGlobal,
      'is_arabic': ar,
    });
    String finalCmd = res.preview;
    final extraWarns = <String>[];
    final usesVkFilter = finalCmd.contains('_vulkan');
    final usesVkCodec = videoCodec.toLowerCase().contains('_vulkan') && decompCodec.isEmpty;
    if (usesVkFilter || usesVkCodec) {
      finalCmd = finalCmd.replaceFirst('ffmpeg -y ', 'ffmpeg -y -init_hw_device vulkan=vk:0 -filter_hw_device vk ');
      if (usesVkCodec) {
        extraWarns.add(ar
            ? '⚠️ ترميز الفيديو عبر Vulkan قد لا يكون مدعوماً في تعريف هاتفك؛ إذا فشل اختر MediaCodec (GPU) أو ترميز المعالج.'
            : '⚠️ Vulkan video encoding may not be supported by your phone GPU driver; use MediaCodec (GPU) or CPU if it fails.');
      }
      if (finalCmd.contains('_mediacodec')) {
        extraWarns.add(ar
            ? '⚠️ فلاتر Vulkan تعمل مع ترميزات المعالج أو Vulkan فقط ولا تعمل مع MediaCodec.'
            : '⚠️ Vulkan filters require CPU or Vulkan encoders, not MediaCodec.');
      }
    }
    setState(() {
      cmdCtrl.text = finalCmd;
      warnings = [...hwWarns, ...res.warnings, ...extraWarns];
    });
  }

  Future<void> _pickInputFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, allowCompression: false);
    if (res != null && res.files.single.path != null) {
      final path = res.files.single.path!;
      setState(() {
        inputPath = path;
        thumbPath = '';
          isRunning = false;
        progress = 0.0;
        statusText = '';
        mediaDetails = ar ? '⏳ جاري قراءة معلومات الملف...' : '⏳ Probing media info...';
      });
      await _refreshCommand();

      final double szMb = (await File(path).length()) / 1048576.0;
      final binPath = await _findEmbeddedFfmpegBin();
      if (binPath != null) {
        (() async {
          try {
            final res = await Process.run(binPath, ['-hide_banner', '-probesize', '50M', '-analyzeduration', '50M', '-i', path], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
            final pOut = '${res.stdout}\n${res.stderr}';
            final bool hasVideo = pOut.contains('Video:');
            double dur = 0.0;
            final durMatch = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
            if (durMatch != null) {
              dur = (int.parse(durMatch.group(1)!) * 3600) +
                  (int.parse(durMatch.group(2)!) * 60) +
                  (double.tryParse(durMatch.group(3)!) ?? 0.0);
            }
            final streamLines = <String>[];
            final foundAudio = <String>[];
            final foundSubs = <String>[];
            for (final rawLine in pOut.split('\n')) {
              final tLine = rawLine.trim();
              if (tLine.startsWith('Stream #')) {
                if (tLine.contains(': Audio:')) {
                  final info = tLine.split(': Audio:').last.trim();
                  final mTag = RegExp(r'\(([^)]+)\)').firstMatch(tLine.split(': Audio:').first);
                  foundAudio.add('#${foundAudio.length + 1} ${mTag != null ? "[${mTag.group(1)}] " : ""}$info');
                  streamLines.add('🎵 Audio: $info');
                } else if (tLine.contains(': Subtitle:')) {
                  final info = tLine.split(': Subtitle:').last.trim();
                  final mTag = RegExp(r'\(([^)]+)\)').firstMatch(tLine.split(': Subtitle:').first);
                  foundSubs.add('#${foundSubs.length + 1} ${mTag != null ? "[${mTag.group(1)}] " : ""}$info');
                  streamLines.add('💬 Subtitle: $info');
                } else if (tLine.contains(': Video:')) {
                  streamLines.add('🎬 Video: ${tLine.split(': Video:').last.trim()}');
                }
              }
            }
            final defSub = foundSubs.indexWhere((e) => e.toLowerCase().contains('(default)'));
            if (!mounted) return;
            setState(() {
              audioTracks = foundAudio;
              selectedAudioTracks = foundAudio.isNotEmpty ? {0} : {};
              subTracks = foundSubs;
              selectedSubTracks = foundSubs.isNotEmpty ? {defSub >= 0 ? defSub : 0} : {};
              showSubTracksDropdown = foundSubs.isNotEmpty;
              embeddedSubMode = 'default';
              embeddedSubIndex = defSub >= 0 ? defSub : 0;
              mediaDurationSec = dur;
              mediaDetails = [
                '${ar ? "الحجم" : "Size"}: ${szMb.toStringAsFixed(1)} MB | ${ar ? "المدة" : "Duration"}: ${(dur ~/ 60).toString().padLeft(2, '0')}:${(dur.toInt() % 60).toString().padLeft(2, '0')}',
                ...streamLines,
              ].join('\n');
            });
            await _refreshCommand();
            if (hasVideo) {
              final tmp = await getTemporaryDirectory();
              final outThumb = '${tmp.path}/preview_${DateTime.now().millisecondsSinceEpoch}.jpg';
              final seekSec = dur > 4 ? (dur * 0.25).toStringAsFixed(1) : '0';
              await Process.run(binPath, ['-y', '-ss', seekSec, '-i', path, '-frames:v', '1', '-q:v', '4', outThumb], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
              if (await File(outThumb).exists() && mounted) {
                setState(() => thumbPath = outThumb);
              }
            }
          } catch (_) {}
        })();
      }
    }
  }

  void _showErrorDialog(String details, {bool isFullLog = false}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(isFullLog ? Icons.terminal : Icons.error_outline, color: isFullLog ? Colors.blueAccent : Colors.redAccent, size: 36),
        title: Text(isFullLog ? (ar ? 'سجل FFmpeg الكامل' : 'Full FFmpeg Log') : (ar ? 'خطأ في المعالجة' : 'Encoding Error')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              details.trim().isEmpty ? (ar ? 'لا توجد سجلات متاحة حالياً.' : 'No logs available.') : details.trim(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          if (!isFullLog && _lastFullLog.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _showErrorDialog(_lastFullLog, isFullLog: true);
              },
              child: Text(ar ? 'السجل الكامل' : 'Full Log'),
            ),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: details));
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.copy),
            label: Text(ar ? 'نسخ' : 'Copy'),
          ),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ar ? 'إغلاق' : 'Close')),
        ],
      ),
    );
  }

  Future<String?> _findEmbeddedFfmpegBin() async {
    if (!Platform.isAndroid) return null;
    try {
      const ch = MethodChannel('ffmpeg_studio/native');
      final dir = await ch.invokeMethod<String>('getNativeLibDir');
      if (dir != null && dir.isNotEmpty) {
        final bin = File('$dir/libffmpeg_exec.so');
        if (await bin.exists()) return bin.path;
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
        if (c == qChar) { inQ = false; } else { buf.write(c); }
      } else if (c == '"' || c == "'") {
        inQ = true;
        qChar = c;
      } else if (c.trim().isEmpty) {
        if (buf.isNotEmpty) { args.add(buf.toString()); buf.clear(); }
      } else {
        buf.write(c);
      }
    }
    if (buf.isNotEmpty) args.add(buf.toString());
    return args;
  }

  String _extractSmartError(String fullLog) {
    final lines = fullLog.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final errLines = lines.where((l) {
      final low = l.toLowerCase();
      return low.contains('error') || low.contains('invalid') || low.contains('failed') || low.contains('cannot') || low.contains('not supported') || low.contains('unknown');
    }).toList();
    if (errLines.isNotEmpty) {
      return errLines.length > 10 ? errLines.sublist(errLines.length - 10).join('\n') : errLines.join('\n');
    }
    return lines.length > 12 ? lines.sublist(lines.length - 12).join('\n') : lines.join('\n');
  }

  Future<void> _scanMediaFile(String cmdStr) async {
    if (!Platform.isAndroid) return;
    try {
      final args = _splitArgs(cmdStr);
      if (args.isNotEmpty) {
        const ch = MethodChannel('ffmpeg_studio/native');
        await ch.invokeMethod('scanFile', {'path': args.last});
      }
    } catch (_) {}
  }

  Future<void> _startEncoding() async {
    final raw = cmdCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => statusText = ar ? '⚠️ اختر ملف مصدر أولاً!' : '⚠️ Select a source file first!');
      return;
    }
    setState(() {
      isRunning = false;
      progress = 0.0;
      statusText = ar ? 'ℹ️ وضع معاينة الأوامر (بدون محرك حالياً)' : 'ℹ️ Command preview mode (no engine attached)';
    });
  }

  Future<void> _stopEncoding() async {
    setState(() {
      isRunning = false;
      statusText = ar ? '⏹️ تم الإيقاف.' : '⏹️ Stopped.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _cleanTempCache(keepThumb: false);
        _resetAllFields();
        SystemNavigator.pop();
      },
      child: DefaultTabController(
        key: ValueKey(_resetKey),
        length: 6,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('FFmpeg Studio', style: TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(icon: const Icon(Icons.receipt_long), onPressed: () => _showErrorDialog(_lastFullLog, isFullLog: true), tooltip: ar ? 'سجل العمليات' : 'Logs'),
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
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                cleanFileName,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _StyledDropdown<String>(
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
        if (thumbPath.isNotEmpty) ...[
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
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Directionality(
              textDirection: mediaDetails.isEmpty ? (ar ? TextDirection.rtl : TextDirection.ltr) : TextDirection.ltr,
              child: Text(
                mediaDetails.isEmpty ? (ar ? 'معلومات الملف ستظهر هنا...' : 'Media details...') : mediaDetails,
                style: const TextStyle(fontSize: 12.5, height: 1.5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<String> _presetOptionsForCodec(String vc) {
    final low = vc.toLowerCase();
    if (low.contains('svtav1')) return ['', '3', '4', '5', '6', '8', '10', '12', '13'];
    if (low.contains('vpx') || low.contains('aom')) return ['', '1', '2', '4', '6', '7'];
    if (low == 'copy' || low.startsWith('none') || low.contains('mediacodec') || low.startsWith('prores')) return [''];
    return ['', 'ultrafast', 'superfast', 'veryfast', 'faster', 'fast', 'medium', 'slow', 'slower', 'veryslow'];
  }

  Widget _buildVideoTab() {
    final codecs = availableVideoCodecs;
    final isDecomp = decompCodec.isNotEmpty;
    final vcLow = (isDecomp ? decompCodec : videoCodec).toLowerCase();
    final allowCrf = !isDecomp && vcLow != 'copy' && !vcLow.startsWith('prores') && !vcLow.startsWith('none');
    final allowBitrate = !isDecomp && vcLow != 'copy' && !vcLow.startsWith('prores') && !vcLow.startsWith('none');
    final allowHighChroma = !isDecomp && !vcLow.contains('svtav1') && !vcLow.contains('mediacodec');
    final allow10Bit = !isDecomp && !vcLow.contains('h264_mediacodec') && !vcLow.contains('av1_mediacodec');

    final qItems = <MapEntry<String, String>>[
      MapEntry('', ar ? 'افتراضي (Default)' : 'Default'),
      MapEntry('0', ar ? '0 - غير مضغوط (Lossless)' : '0 - Lossless (Uncompressed)'),
      MapEntry('14', ar ? '14 - جودة أرشيفية فائقة' : '14 - Archival Ultra'),
      MapEntry('16', ar ? '16 - جودة فائقة جداً' : '16 - Ultra High'),
      MapEntry('18', ar ? '18 - شبه خالٍ من الفقدان' : '18 - Visually Lossless'),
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
        Opacity(
          opacity: isDecomp ? 0.45 : 1.0,
          child: _StyledDropdown<String>(
            value: videoCodec,
            decoration: InputDecoration(labelText: ar ? 'ترميز الفيديو (-c:v)' : 'Video Codec (-c:v)'),
            items: codecs.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: isDecomp ? null : (v) {
            if (v != null) {
              setState(() {
                videoCodec = v;
                preset = '';
                if (v == 'copy' || v.startsWith('prores') || v.startsWith('ffv1')) {
                  crf = '';
                  crfPreset = '';
                  customCrf = false;
                }
              });
              _refreshCommand();
            }
          },
          ),
        ),
        const SizedBox(height: 12),
        Opacity(
          opacity: allowCrf ? 1.0 : 0.45,
          child: _StyledDropdown<String>(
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
        Opacity(
          opacity: allowBitrate ? 1.0 : 0.45,
          child: _StyledDropdown<String>(
            value: allowBitrate ? vBitratePreset : '',
            decoration: InputDecoration(labelText: ar ? 'معدل البت (-b:v — مهم لكرت الشاشة)' : 'Video Bitrate (-b:v)'),
            items: brItems.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: allowBitrate ? (v) {
              if (v != null) {
                setState(() { vBitratePreset = v; customVBitrate = v == 'custom'; if (!customVBitrate) vBitrate = v; });
                _refreshCommand();
              }
            } : null,
          ),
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
        Opacity(
          opacity: (hasPresets && !isDecomp) ? 1.0 : 0.45,
          child: _StyledDropdown<String>(
            value: preset,
            decoration: InputDecoration(labelText: (hasPresets && !isDecomp) ? (ar ? 'سرعة الضغط (-preset)' : 'Speed') : (ar ? 'السرعة (غير متاحة)' : 'Speed (N/A)')),
            items: pOpts.map((p) => DropdownMenuItem(value: p, child: Text(p.isEmpty ? (ar ? 'افتراضي' : 'Default') : p))).toList(),
            onChanged: (hasPresets && !isDecomp) ? (v) { if (v != null) { setState(() => preset = v); _refreshCommand(); } } : null,
          ),
        ),
        const SizedBox(height: 12),
        Opacity(
          opacity: isDecomp ? 0.45 : 1.0,
          child: Row(children: [
            Expanded(
              child: _StyledDropdown<String>(
                value: bitDepth,
              labelText: ar ? 'عمق الألوان' : 'Color Depth',
              items: [
                const DropdownMenuItem(value: '8', child: Text('\u200E8-bit')),
                DropdownMenuItem(
                  value: '10',
                  enabled: allow10Bit,
                  child: Text(allow10Bit ? '\u200E10-bit (HDR/Pro)' : (ar ? '\u200E10-bit (غير مدعوم)' : '\u200E10-bit (N/A)'), style: TextStyle(color: allow10Bit ? null : Colors.grey)),
                ),
              ],
              onChanged: (v) { if (v != null && (v != '10' || allow10Bit)) { setState(() => bitDepth = v); _refreshCommand(); } },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StyledDropdown<String>(
              value: chroma,
              labelText: ar ? 'تنسيق البكسل' : 'Chroma',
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
              onChanged: isDecomp ? null : (v) { if (v != null && (v == '420' || allowHighChroma)) { setState(() => chroma = v); _refreshCommand(); } },
            ),
          ),
        ]),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => setState(() => showDecompPanel = !showDecompPanel),
          icon: Icon(showDecompPanel ? Icons.expand_less : Icons.expand_more),
          label: Text(
            decompCodec.isEmpty
                ? (ar ? 'فك ضغط الفيديو' : 'Video Decompression')
                : (decompCodec == 'ffv1'
                    ? (ar ? 'فك ضغط الفيديو: احتفاظ بالجودة (FFV1)' : 'Decompression: Lossless (FFV1)')
                    : (ar ? 'فك ضغط الفيديو: غير مضغوط (Raw)' : 'Decompression: Uncompressed (Raw)')),
          ),
        ),
        if (showDecompPanel) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                for (final opt in [
                  MapEntry('ffv1', ar ? 'فك الضغط مع الاحتفاظ بالجودة (FFV1)' : 'Lossless Decompression (FFV1)'),
                  MapEntry('rawvideo', ar ? 'فك الضغط الكامل غير مضغوط (Raw Video)' : 'Full Uncompressed (Raw Video)'),
                ])
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() {
                        decompCodec = (decompCodec == opt.key) ? '' : opt.key;
                        if (decompCodec.isNotEmpty) {
                          preset = '';
                          crf = '';
                          crfPreset = '';
                          customCrf = false;
                          vBitrate = '';
                          vBitratePreset = '';
                          customVBitrate = false;
                        }
                      });
                      _refreshCommand();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: decompCodec == opt.key ? Theme.of(context).colorScheme.primary : Colors.grey,
                                width: 2,
                              ),
                            ),
                            child: decompCodec == opt.key
                                ? Center(
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(opt.value, style: const TextStyle(fontSize: 13.5))),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _scanTracksNow(bool forAudio) async {
    if (inputPath.isEmpty) return;
    final binPath = await _findEmbeddedFfmpegBin();
    if (binPath == null) return;
    final res = await Process.run(binPath, ['-hide_banner', '-probesize', '50M', '-analyzeduration', '50M', '-i', inputPath], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
    final pOut = '${res.stdout}\n${res.stderr}';
    final foundA = <String>[], foundS = <String>[];
    for (final r in pOut.split('\n')) {
      final t = r.trim();
      if (t.startsWith('Stream #')) {
        if (t.contains(': Audio:')) foundA.add('#${foundA.length + 1} ${t.split(': Audio:').last.trim()}');
        if (t.contains(': Subtitle:')) foundS.add('#${foundS.length + 1} ${t.split(': Subtitle:').last.trim()}');
      }
    }
    if (!mounted) return;
    setState(() {
      audioTracks = foundA;
      subTracks = foundS;
      if (forAudio) showAudioTracksPanel = true;
      if (!forAudio && foundS.isNotEmpty) {
        final defS = foundS.indexWhere((e) => e.toLowerCase().contains('(default)'));
        final idxS = defS >= 0 ? defS : 0;
        embeddedSubMode = 'default';
        embeddedSubIndex = idxS;
        selectedSubTracks = {idxS};
        showSubTracksDropdown = true;
      }
    });
    await _refreshCommand();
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
        _StyledDropdown<String>(
          value: audioCodec,
          decoration: InputDecoration(labelText: ar ? 'ترميز الصوت (-c:a)' : 'Audio Codec'),
          items: aCodecs.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) { if (v != null) { setState(() => audioCodec = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        _StyledDropdown<String>(
          value: audioChannels,
          labelText: ar ? 'القنوات الصوتية' : 'Audio Channels',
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
        _StyledDropdown<String>(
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
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => audioTracks.isEmpty ? _scanTracksNow(true) : setState(() => showAudioTracksPanel = !showAudioTracksPanel),
          icon: const Icon(Icons.audiotrack),
          label: Text(ar ? 'أصوات الفيديو المتاحة (${audioTracks.length})' : 'Available Audio Tracks (${audioTracks.length})'),
        ),
        if (showAudioTracksPanel && audioTracks.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: FilledButton.tonal(onPressed: () { setState(() { audioSelectSpecificMode = false; selectedAudioTracks = Set<int>.from(List.generate(audioTracks.length, (i) => i)); }); _refreshCommand(); }, child: Text(ar ? 'تحديد الكل' : 'Select All'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: () => setState(() => audioSelectSpecificMode = true), child: Text(ar ? 'اختيار محدد' : 'Specific'))),
          ]),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.withValues(alpha: 0.35))),
            child: Column(children: List.generate(audioTracks.length, (idx) {
              final sel = selectedAudioTracks.contains(idx);
              return InkWell(
                onTap: () { setState(() { sel ? selectedAudioTracks.remove(idx) : selectedAudioTracks.add(idx); }); _refreshCommand(); },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(children: [
                    Container(
                      width: 22, height: 22,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: sel ? Theme.of(context).colorScheme.primary : Colors.grey, width: 2)),
                      child: sel ? Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle))) : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text(audioTracks[idx], style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))),
                  ]),
                ),
              );
            })),
          ),
        ],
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
              setState(() { subPath = res.files.single.path!; subMode = 2; });
              _refreshCommand();
            }
          },
          icon: const Icon(Icons.subtitles),
          label: Text(subPath.isEmpty ? (ar ? 'اختر ملف ترجمة (.srt / .ass)' : 'Select Subtitle') : subPath.split('/').last),
        ),
        const SizedBox(height: 12),
        _StyledDropdown<int>(
          value: subMode,
          labelText: ar ? 'وضع الترجمة' : 'Subtitle Mode',
          items: [
            DropdownMenuItem(value: 2, child: Text(ar ? 'دمج بدون حرق (Softsub - افتراضي)' : 'Soft Subtitle (Softsub)')),
            DropdownMenuItem(value: 1, child: Text(ar ? 'حرق الترجمة (Hardsub)' : 'Burn-in (Hardsub)')),
            DropdownMenuItem(value: 0, child: Text(ar ? 'بدون ترجمة خارجية' : 'No external subtitle')),
          ],
          onChanged: (v) { if (v != null) { setState(() => subMode = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: FilledButton.tonal(onPressed: () { setState(() { embeddedSubMode = 'all'; selectedSubTracks = Set<int>.from(List.generate(subTracks.length, (i) => i)); }); _refreshCommand(); }, child: Text(ar ? 'كل التراكات' : 'All Tracks', style: const TextStyle(fontSize: 12)))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton.tonal(onPressed: () { setState(() { embeddedSubMode = 'none'; selectedSubTracks = {}; }); _refreshCommand(); }, child: Text(ar ? 'إلغاء الكل' : 'Remove All', style: const TextStyle(fontSize: 12)))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: () => _scanTracksNow(false), child: Text(ar ? 'فحص التراكات' : 'Scan Tracks', style: const TextStyle(fontSize: 12)))),
        ]),
        if (subTracks.isNotEmpty) ...[
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final summary = embeddedSubMode == 'none'
                  ? (ar ? 'تم إلغاء جميع الترجمات' : 'All subtitles removed')
                  : selectedSubTracks.isEmpty
                      ? (ar ? 'اختر ترجمة أو أكثر...' : 'Select subtitle track(s)...')
                      : selectedSubTracks.length == subTracks.length && subTracks.length > 1
                          ? (ar ? 'كل التراكات (${subTracks.length})' : 'All Tracks (${subTracks.length})')
                          : (selectedSubTracks.toList()..sort()).map((i) => subTracks[i]).join(' ، ');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => showSubTracksDropdown = !showSubTracksDropdown),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: ar ? 'الترجمات المدمجة في الفيديو' : 'Embedded Video Subtitles',
                        filled: true,
                        fillColor: isDark ? const Color(0xFF181820) : Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        suffixIcon: Icon(showSubTracksDropdown ? Icons.arrow_drop_up : Icons.arrow_drop_down),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.35))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.35))),
                      ),
                      child: Directionality(textDirection: TextDirection.ltr, child: Text(summary, style: const TextStyle(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ),
                  ),
                  if (showSubTracksDropdown) ...[
                    const SizedBox(height: 6),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 286),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.withValues(alpha: 0.35)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Scrollbar(
                          thumbVisibility: true,
                          radius: const Radius.circular(8),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            shrinkWrap: true,
                            itemCount: subTracks.length,
                        itemBuilder: (ctx, i) {
                          final sel = selectedSubTracks.contains(i);
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() {
                                sel ? selectedSubTracks.remove(i) : selectedSubTracks.add(i);
                                embeddedSubMode = selectedSubTracks.isEmpty ? 'default' : 'custom';
                              });
                              _refreshCommand();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              child: Row(children: [
                                Container(
                                  width: 22, height: 22,
                                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: sel ? Theme.of(context).colorScheme.primary : Colors.grey, width: 2)),
                                  child: sel ? Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle))) : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text(subTracks[i], style: TextStyle(fontSize: 13.5, color: isDark ? Colors.white : Colors.black87), overflow: TextOverflow.ellipsis))),
                              ]),
                            ),
                          );
                        },
                      ),
                      ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  String _wrapVulkanFilter(String coreFilter) {
    final upFmt = bitDepth == '10' ? 'p010le' : 'nv12';
    final isVkEnc = videoCodec.toLowerCase().contains('_vulkan') && decompCodec.isEmpty;
    final outSwFmt = bitDepth == '10' ? 'yuv420p10le' : 'yuv420p';
    return isVkEnc ? 'format=$upFmt,hwupload,$coreFilter' : 'format=$upFmt,hwupload,$coreFilter,hwdownload,format=$upFmt,format=$outSwFmt';
  }

  String _buildScaleFilter(int longEdge, int shortEdge) {
    if (useVulkanFilters && supportedFilters.contains('scale_vulkan')) {
      final core = autoAspectScale
          ? "scale_vulkan=w='if(gte(iw,ih),$longEdge,-2)':h='if(gte(iw,ih),-2,$longEdge)':scaler=lanczos"
          : "scale_vulkan=w=$longEdge:h=$shortEdge:scaler=lanczos";
      return _wrapVulkanFilter(core);
    }
    if (autoAspectScale) {
      return "scale='if(gte(iw,ih),$longEdge,-2)':'if(gte(iw,ih),-2,$longEdge)':flags=lanczos";
    }
    return "scale=$longEdge:$shortEdge:flags=lanczos";
  }

  Widget _buildFiltersTab() {
    final hasVkDenoise = useVulkanFilters && supportedFilters.contains('nlmeans_vulkan');
    final denoiseFilter = hasVkDenoise
        ? _wrapVulkanFilter('nlmeans_vulkan=s=3.0:p=7:r=15')
        : 'hqdn3d=4.0:3.0:6.0:4.5';
    final vkTag = useVulkanFilters ? ' (Vulkan)' : '';
    final presets = <String, String>{
      if (ar) 'رفع الدقة إلى HD (720p)$vkTag': _buildScaleFilter(1280, 720)
      else 'Upscale to HD (720p)$vkTag': _buildScaleFilter(1280, 720),
      if (ar) 'رفع الدقة إلى FHD (1080p)$vkTag': _buildScaleFilter(1920, 1080)
      else 'Upscale to FHD (1080p)$vkTag': _buildScaleFilter(1920, 1080),
      if (ar) 'رفع الدقة إلى 4K (2160p)$vkTag': _buildScaleFilter(3840, 2160)
      else 'Upscale to 4K (2160p)$vkTag': _buildScaleFilter(3840, 2160),
      if (ar) 'إزالة التشويش الاحترافية (Denoise)$vkTag': denoiseFilter
      else 'Pro Denoise Filter$vkTag': denoiseFilter,
      if (ar) 'تصفية وزيادة الحدة والتفاصيل (Sharpen)': 'cas=strength=0.45'
      else 'Sharpen & Detail Enhance (CAS)': 'cas=strength=0.45',
      if (ar) 'تحسين التباين والألوان الذكي (Enhance)': 'eq=contrast=1.06:saturation=1.08:brightness=0.01'
      else 'Smart Contrast & Color Enhance': 'eq=contrast=1.06:saturation=1.08:brightness=0.01',
      if (ar) 'إزالة التشابك وتنعيم الحركة (BWDIF)': 'bwdif=mode=1:parity=-1:deint=0'
      else 'Deinterlace & Smooth Motion (BWDIF)': 'bwdif=mode=1:parity=-1:deint=0',
      if (ar) 'تحويل إلى HDR10 القياسي (BT.2020 PQ)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100'
      else 'Convert to HDR10 (BT.2020 PQ)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100',
      if (ar) 'تحويل HDR إلى SDR طبيعي': 'zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable,zscale=p=bt709:t=bt709:m=bt709:r=tv'
      else 'HDR to Natural SDR': 'zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable,zscale=p=bt709:t=bt709:m=bt709:r=tv',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(ar ? 'تسريع كرت الشاشة (Vulkan GPU)' : 'Vulkan GPU Filter Acceleration', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: Text(ar ? 'لتسريع رفع الدقة وإزالة التشويش ودمج الصور' : 'Accelerate upscaling, denoising & image merge', style: const TextStyle(fontSize: 12)),
          value: useVulkanFilters,
          onChanged: (v) async {
            setState(() => useVulkanFilters = v);
            await _prepareMergeImagesCommand();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(ar ? 'ضبط الأبعاد تلقائياً عند رفع الدقة' : 'Auto Aspect Ratio on Upscale', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: Text(ar ? 'يحافظ على أبعاد الفيديو الأصلية أياً كانت بدون مطّ' : 'Preserves exact original aspect ratio without stretching', style: const TextStyle(fontSize: 12)),
          value: autoAspectScale,
          onChanged: (v) => setState(() => autoAspectScale = v),
        ),
        const SizedBox(height: 8),
        _StyledDropdown<String>(
          value: '',
          labelText: ar ? 'قوالب الفلاتر السريعة' : 'Quick Filter Presets',
          items: [DropdownMenuItem(value: '', child: Text(ar ? 'اختر قالباً لإضافته...' : 'Choose preset...')), ...presets.entries.map((e) => DropdownMenuItem(value: e.value, child: Text(e.key, overflow: TextOverflow.ellipsis)))],
          onChanged: (v) {
            if (v != null && v.isNotEmpty) {
              setState(() {
                vfChain = vfChain.isEmpty ? v : '$vfChain,$v';
                vfCtrl.text = vfChain;
              });
              _refreshCommand();
            }
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: vfCtrl,
          maxLines: 2,
          minLines: 1,
          decoration: InputDecoration(
            labelText: ar ? 'سلسلة فلاتر الفيديو (-vf)' : 'Video Filter Chain (-vf)',
            suffixIcon: vfChain.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        vfChain = '';
                        vfCtrl.clear();
                      });
                      _refreshCommand();
                    },
                  )
                : null,
          ),
          onChanged: (v) {
            vfChain = v;
            _refreshCommand();
          },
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
        vArgs = '-vf scale=trunc(iw/2)*2:trunc(ih/2)*2 -pix_fmt yuv420p -c:v libsvtav1 -crf $crfVal -preset 6 -svtav1-params lp=1:lookahead=0 -frames:v 1';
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

  Future<void> _probeExtractVideoFrames(String vp) async {
    final binPath = await _findEmbeddedFfmpegBin();
    if (binPath == null) return;
    final r = await Process.run(binPath, ['-hide_banner', '-i', vp], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
    final pOut = '${r.stdout}\n${r.stderr}';
    double dur = 0.0;
    final dm = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
    if (dm != null) {
      dur = (int.parse(dm.group(1)!) * 3600) + (int.parse(dm.group(2)!) * 60) + (double.tryParse(dm.group(3)!) ?? 0.0);
    }
    double vidFps = 23.976;
    final fm = RegExp(r'([\d.]+)\s*fps').firstMatch(pOut);
    if (fm != null) vidFps = double.tryParse(fm.group(1)!) ?? 23.976;
    final targetFps = extractFpsMode == 'all' ? vidFps : (double.tryParse(extractFpsMode) ?? 1.0);
    if (mounted) {
      setState(() {
        mediaDurationSec = dur;
        extractTotalFrames = dur > 0 ? (dur * targetFps).round() : 0;
      });
    }
  }

  Future<void> _prepareExtractFramesCommand() async {
    if (extractVideoPath.isEmpty) return;
    await _probeExtractVideoFrames(extractVideoPath);
    Directory baseDir = Platform.isAndroid ? Directory('/storage/emulated/0/Download/FFmpegStudio') : await getApplicationDocumentsDirectory();
    final vidName = extractVideoPath.split('/').last.replaceAll(RegExp(r'\.[^.]+\$'), '');
    final framesDir = Directory('${baseDir.path}/${vidName}_frames');
    if (!await framesDir.exists()) await framesDir.create(recursive: true);
    final vfPart = extractFpsMode == 'all' ? '' : '-vf fps=$extractFpsMode ';
    final encPart = extractImgFmt == 'jpg' ? '-c:v mjpeg -q:v 2' : (extractImgFmt == 'webp' ? '-c:v libwebp -quality 92 -compression_level 1' : '-c:v png -compression_level 1');
    setState(() {
      cmdCtrl.text = 'ffmpeg -y -i "$extractVideoPath" $vfPart$encPart "${framesDir.path}/frame_%06d.$extractImgFmt"';
      statusText = '';
    });
  }

  Future<void> _prepareMergeImagesCommand() async {
    if (mergeImgPaths.isEmpty) return;
    final fpsVal = (double.tryParse(mergeFps.trim()) ?? 24.0).clamp(0.1, 240.0);
    Directory baseDir = Platform.isAndroid ? Directory('/storage/emulated/0/Download/FFmpegStudio') : await getApplicationDocumentsDirectory();
    if (!await baseDir.exists()) await baseDir.create(recursive: true);
    final tmpDir = await getTemporaryDirectory();
    final listFile = File('${tmpDir.path}/ff_img_list_${DateTime.now().millisecondsSinceEpoch}.txt');
    final sorted = List<String>.from(mergeImgPaths)..sort();
    final durPerFrame = (1.0 / fpsVal).toStringAsFixed(6);
    final sb = StringBuffer();
    for (final p in sorted) {
      final safeP = p.replaceAll("'", "'\\''");
      sb.writeln("file '$safeP'");
      sb.writeln("duration $durPerFrame");
    }
    sb.writeln("file '${sorted.last.replaceAll("'", "'\\''")}'");
    await listFile.writeAsString(sb.toString());
    final outVid = '${baseDir.path}/merged_images_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final vEnc = mergeCodec.contains('mediacodec') ? '-c:v $mergeCodec -b:v 8000k -pix_fmt nv12' : '-c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p';
    final fpsStr = mergeFps.trim().isEmpty ? '24' : mergeFps.trim();
    final audioIn = mergeAudioPath.isNotEmpty ? ' -i "$mergeAudioPath"' : '';
    final audioOut = mergeAudioPath.isNotEmpty ? ' -c:a aac -b:a 192k -shortest' : '';
    setState(() {
      mediaDurationSec = sorted.length / fpsVal;
      final vkInit = (useVulkanFilters && supportedFilters.contains('scale_vulkan')) ? '-init_hw_device vulkan=vk:0 -filter_hw_device vk ' : '';
      cmdCtrl.text = 'ffmpeg -y $vkInit-f concat -safe 0 -i "${listFile.path}"$audioIn -vf "${(useVulkanFilters && supportedFilters.contains('scale_vulkan')) ? "format=nv12,hwupload,scale_vulkan=trunc(iw/2)*2:trunc(ih/2)*2,hwdownload,format=nv12" : "scale=trunc(iw/2)*2:trunc(ih/2)*2"}" -r $fpsStr $vEnc$audioOut "$outVid"';
      statusText = '';
    });
  }

  Widget _buildImagesTab() {
    final cleanImgName = inputPath.isEmpty ? '' : inputPath.split('/').last;
    final cleanVidName = extractVideoPath.isEmpty ? '' : extractVideoPath.split('/').last;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(ar ? 'تحويل صورة' : 'Convert', style: const TextStyle(fontSize: 12))),
            ButtonSegment(value: 1, label: Text(ar ? 'استخراج فريمات' : 'Extract Frames', style: const TextStyle(fontSize: 12))),
            ButtonSegment(value: 2, label: Text(ar ? 'دمج صور لفيديو' : 'Images -> Video', style: const TextStyle(fontSize: 12))),
          ],
          selected: {imgToolMode},
          onSelectionChanged: (s) => setState(() => imgToolMode = s.first),
        ),
        const SizedBox(height: 16),
        if (imgToolMode == 0) ...[
          FilledButton.icon(
            onPressed: () async {
              final res = await FilePicker.platform.pickFiles(type: FileType.image, allowCompression: false);
              if (res != null && res.files.single.path != null) { setState(() => inputPath = res.files.single.path!); await _prepareImageCommand(); }
            },
            icon: const Icon(Icons.image_search),
            label: Text(ar ? 'اختر صورة' : 'Select Image'),
          ),
          if (cleanImgName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Directionality(textDirection: TextDirection.ltr, child: Text(cleanImgName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis))),
          ],
          const SizedBox(height: 16),
          _StyledDropdown<String>(
            value: imgFormat,
            labelText: ar ? 'صيغة الصورة' : 'Image Format',
            items: const [
              DropdownMenuItem(value: 'webp', child: Text('WebP')),
              DropdownMenuItem(value: 'avif', child: Text('AVIF (ضغط حديث فائق)')),
              DropdownMenuItem(value: 'jpg', child: Text('JPEG (JPG)')),
              DropdownMenuItem(value: 'png', child: Text('PNG (بدون فقدان)')),
            ],
            onChanged: (v) async { if (v != null) { setState(() => imgFormat = v); await _prepareImageCommand(); } },
          ),
          if (imgFormat != 'png') ...[
            const SizedBox(height: 16),
            Text(ar ? 'جودة الصورة: ${imgQuality.toInt()}%' : 'Image Quality: ${imgQuality.toInt()}%', style: const TextStyle(fontWeight: FontWeight.w600)),
            Slider(value: imgQuality, min: 10, max: 100, divisions: 18, label: '${imgQuality.toInt()}%', onChanged: (v) async { setState(() => imgQuality = v); await _prepareImageCommand(); }),
          ],
        ] else if (imgToolMode == 1) ...[
          FilledButton.icon(
            onPressed: () async {
              final res = await FilePicker.platform.pickFiles(type: FileType.video);
              if (res != null && res.files.single.path != null) { final vp = res.files.single.path!; setState(() => extractVideoPath = vp); await _prepareExtractFramesCommand(); }
            },
            icon: const Icon(Icons.video_library),
            label: Text(ar ? 'اختر فيديو لاستخراج صوره' : 'Select Video to Extract Frames'),
          ),
          if (cleanVidName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Directionality(textDirection: TextDirection.ltr, child: Text(cleanVidName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis))),
            if (extractTotalFrames > 0) ...[
              const SizedBox(height: 4),
              Center(child: Text(ar ? 'إجمالي الفريمات: $extractTotalFrames فريم' : 'Total Frames: $extractTotalFrames frames', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
            ],
          ],
          const SizedBox(height: 14),
          _StyledDropdown<String>(
            value: extractFpsMode,
            labelText: ar ? 'معدل استخراج الفريمات' : 'Frame Extraction Rate',
            items: [
              DropdownMenuItem(value: 'all', child: Text(ar ? 'كل الفريمات (All Frames)' : 'All Frames')),
              DropdownMenuItem(value: '1', child: Text(ar ? 'فريم واحد كل ثانية (1 fps)' : '1 frame/sec (1 fps)')),
              DropdownMenuItem(value: '5', child: Text(ar ? '5 فريمات في الثانية (5 fps)' : '5 frames/sec (5 fps)')),
              DropdownMenuItem(value: '10', child: Text(ar ? '10 فريمات في الثانية (10 fps)' : '10 frames/sec (10 fps)')),
            ],
            onChanged: (v) async { if (v != null) { setState(() => extractFpsMode = v); await _prepareExtractFramesCommand(); } },
          ),
          const SizedBox(height: 12),
          _StyledDropdown<String>(
            value: extractImgFmt,
            labelText: ar ? 'صيغة الصور المستخرجة' : 'Extracted Image Format',
            items: [
              DropdownMenuItem(value: 'jpg', child: Text(ar ? 'JPG جودة عالية (الأسرع والأخف)' : 'JPG High Quality (Fastest)')),
              DropdownMenuItem(value: 'webp', child: Text(ar ? 'WebP سريع (حجم صغير)' : 'WebP Fast')),
              DropdownMenuItem(value: 'png', child: Text(ar ? 'PNG سريع (بدون فقدان)' : 'PNG Fast Lossless')),
            ],
            onChanged: (v) async { if (v != null) { setState(() => extractImgFmt = v); await _prepareExtractFramesCommand(); } },
          ),
        ] else ...[
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () async {
                  final dirPath = await FilePicker.platform.getDirectoryPath();
                  if (dirPath != null) {
                    final dir = Directory(dirPath);
                    final imgs = dir
                        .listSync()
                        .whereType<File>()
                        .map((f) => f.path)
                        .where((p) => RegExp(r'\.(jpg|jpeg|png|webp|avif|bmp)\$', caseSensitive: false).hasMatch(p))
                        .toList()
                      ..sort();
                    if (imgs.isNotEmpty) {
                      setState(() => mergeImgPaths = imgs);
                      await _prepareMergeImagesCommand();
                    }
                  }
                },
                icon: const Icon(Icons.folder_open),
                label: Text(ar ? 'اختر مجلد صور' : 'Select Folder', style: const TextStyle(fontSize: 12.5)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: true, allowCompression: false);
                  if (res != null && res.paths.whereType<String>().isNotEmpty) { setState(() => mergeImgPaths = res.paths.whereType<String>().toList()); await _prepareMergeImagesCommand(); }
                },
                icon: const Icon(Icons.collections),
                label: Text(ar ? 'صور منفردة' : 'Select Images', style: const TextStyle(fontSize: 12.5)),
              ),
            ),
          ]),
          if (mergeImgPaths.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Text(ar ? 'تم تحديد ${mergeImgPaths.length} صورة' : '${mergeImgPaths.length} images selected', style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
          const SizedBox(height: 14),
          _StyledDropdown<String>(
            value: mergeFpsPreset,
            labelText: ar ? 'سرعة الإطارات (FPS)' : 'Framerate (FPS)',
            items: [
              const DropdownMenuItem(value: '23.976', child: Text('23.976 fps (سينما / أنمي أصلي)')),
              const DropdownMenuItem(value: '24', child: Text('24 fps (سينما)')),
              const DropdownMenuItem(value: '25', child: Text('25 fps (PAL)')),
              const DropdownMenuItem(value: '29.97', child: Text('29.97 fps (NTSC)')),
              const DropdownMenuItem(value: '30', child: Text('30 fps (قياسي)')),
              const DropdownMenuItem(value: '60', child: Text('60 fps (سلس)')),
              DropdownMenuItem(value: 'custom', child: Text(ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...')),
            ],
            onChanged: (v) async {
              if (v != null) {
                setState(() { mergeFpsPreset = v; customMergeFps = v == 'custom'; if (!customMergeFps) mergeFps = v; });
                await _prepareMergeImagesCommand();
              }
            },
          ),
          if (customMergeFps) ...[
            const SizedBox(height: 8),
            TextFormField(
              initialValue: mergeFps,
              decoration: InputDecoration(labelText: ar ? 'أدخل عدد الفريمات المخصص (مثال: 23.976 أو 15)' : 'Custom FPS (e.g. 23.976 or 15)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) async { mergeFps = v; await _prepareMergeImagesCommand(); },
            ),
          ],
          const SizedBox(height: 12),
          _StyledDropdown<String>(
            value: mergeCodec,
            labelText: ar ? 'ترميز الفيديو الناتج' : 'Output Video Codec',
            items: [
              if (availableVideoCodecs.contains('hevc_mediacodec')) DropdownMenuItem(value: 'hevc_mediacodec', child: Text(ar ? 'hevc_mediacodec (كرت الشاشة - سريع جداً)' : 'hevc_mediacodec (GPU Fast)')),
              if (availableVideoCodecs.contains('h264_mediacodec')) DropdownMenuItem(value: 'h264_mediacodec', child: Text(ar ? 'h264_mediacodec (كرت الشاشة - متوافق)' : 'h264_mediacodec (GPU)')),
              DropdownMenuItem(value: 'libx264', child: Text(ar ? 'libx264 (المعالج - سريع)' : 'libx264 (CPU Fast)')),
            ],
            onChanged: (v) async { if (v != null) { setState(() => mergeCodec = v); await _prepareMergeImagesCommand(); } },
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(type: FileType.audio);
                  if (res != null && res.files.single.path != null) {
                    setState(() => mergeAudioPath = res.files.single.path!);
                    await _prepareMergeImagesCommand();
                  }
                },
                icon: const Icon(Icons.audiotrack),
                label: Text(
                  mergeAudioPath.isEmpty ? (ar ? 'إضافة صوت' : 'Add Audio') : mergeAudioPath.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (mergeAudioPath.isNotEmpty) ...[
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () async {
                  setState(() => mergeAudioPath = '');
                  await _prepareMergeImagesCommand();
                },
              ),
            ],
          ]),
        ],
      ],
    );
  }

  Widget _buildBottomBar() {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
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
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: ar ? Alignment.centerLeft : Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Directionality(
                      textDirection: (statusText.contains('%') || statusText.contains('/')) ? TextDirection.ltr : (ar ? TextDirection.rtl : TextDirection.ltr),
                      child: Text(statusText, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ),
            ]),
          ],
        ),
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
