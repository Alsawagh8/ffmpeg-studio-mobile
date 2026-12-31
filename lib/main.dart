import 'dart:convert';
import 'dart:async';
import 'dart:ui' as ui;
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
    String selectedLabel = '';
    for (final it in items) {
      if (it.value == value && it.child is Text) {
        selectedLabel = (it.child as Text).data ?? '';
        break;
      }
    }
    final dynamicHeight = (MediaQuery.sizeOf(context).height * 0.34).clamp(220.0, 290.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        return DropdownMenu<T>(
          width: constraints.maxWidth,
          controller: TextEditingController(text: selectedLabel),
          initialSelection: null,
          enabled: onChanged != null,
          label: Text(labelText ?? decoration?.labelText ?? '', overflow: TextOverflow.ellipsis),
          menuHeight: dynamicHeight,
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
  bool isArabic = WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar';
  ThemeMode themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadAppPrefs();
  }

  Future<void> _loadAppPrefs() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/app_prefs.txt');
      if (await f.exists()) {
        final lines = (await f.readAsString()).split('\n');
        if (!mounted) return;
        setState(() {
          if (lines.isNotEmpty && (lines[0] == 'ar' || lines[0] == 'en')) {
            isArabic = lines[0] == 'ar';
          }
          if (lines.length > 1) {
            if (lines[1] == 'dark') themeMode = ThemeMode.dark;
            else if (lines[1] == 'light') themeMode = ThemeMode.light;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _saveAppPrefs() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/app_prefs.txt');
      final tStr = themeMode == ThemeMode.dark ? 'dark' : (themeMode == ThemeMode.light ? 'light' : 'system');
      await f.writeAsString('${isArabic ? "ar" : "en"}\n$tStr');
    } catch (_) {}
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
        onToggleLang: () { setState(() => isArabic = !isArabic); _saveAppPrefs(); },
        onToggleTheme: () { setState(() => themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark); _saveAppPrefs(); },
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
  Uint8List? thumbBytes;
  String mediaDetails = '';
  String format = 'mkv';
  bool isSourceHdr = false;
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
  String fontsDir = '';
  String customOutputDir = '';
  int fontsCount = 0;
  String _prepInput = '';
  String _prepDir = '';
  Future<void>? _prepFuture;
  int subMode = 2;
  List<String> audioTracks = [];
  int detectedVideoHeight = 0;
  List<MapEntry<String, String>> extraVideoEncoders = [];
  List<MapEntry<String, String>> extraAudioEncoders = [];
  List<MapEntry<String, String>> allFfmpegFilters = [];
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
  List<String> convertImgPaths = [];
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
  String mergeBitDepth = '8';
  final cmdCtrl = TextEditingController();
  List<String> warnings = [];
  bool isRunning = false;
  bool _cancelRequested = false;
  Process? _activeProcess;
  int _runGen = 0;
  double progress = 0.0;
  double mediaDurationSec = 0.0;
  double mediaSourceFps = 0.0;
  String statusText = '';
  final ValueNotifier<({double ratio, String text})> _progressNotifier =
      ValueNotifier<({double ratio, String text})>((ratio: 0.0, text: ''));
  void _syncProgress([double? p, String? s]) {
    if (p != null) progress = p;
    if (s != null) statusText = s;
    _progressNotifier.value = (ratio: progress, text: statusText);
  }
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
    _loadSavedFontsDir();
    _loadSavedOutputDir();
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

  Future<void> _cleanTempCache({bool keepThumb = true, bool keepSubPrep = false}) async {
    if (keepThumb) return;
    final dirs = <Directory>[];
    try { dirs.add(await getTemporaryDirectory()); } catch (_) {}
    try { dirs.add(await getApplicationCacheDirectory()); } catch (_) {}
    for (final d in dirs) {
      try {
        if (await d.exists()) {
          await for (final entity in d.list()) {
            final name = entity.path.split('/').last;
            if (keepSubPrep && (name.startsWith('att_') || name.startsWith('subprep_') || name.startsWith('preview_'))) {
              continue;
            }
            try { await entity.delete(recursive: true); } catch (_) {}
          }
        }
      } catch (_) {}
    }
    if (!keepSubPrep) {
      try { await FilePicker.platform.clearTemporaryFiles(); } catch (_) {}
    }
  }

  Future<void> _detectAvailableEncoders() async {
    final fSet = <String>{'scale', 'cas', 'zscale', 'hqdn3d', 'bwdif'};
    final found = <String>[
      'copy', 'hevc_mediacodec (GPU)', 'h264_mediacodec (GPU)', 'av1_mediacodec (GPU)',
      'libsvtav1', 'libx265', 'libx264', 'libvpx-vp9',
      'prores_ks (Proxy - 0)', 'prores_ks (LT - 1)', 'prores_ks (Standard - 2)',
      'prores_ks (HQ - 3)', 'prores_ks (4444 - 4)', 'prores', 'prores_aw', 'libaom-av1',
      'libvpx (VP8)', 'mpeg4', 'mpeg2video', 'wmv2', 'ffv1 (Lossless)', 'gif', 'libwebp', 'apng', 'none',
    ];
    final bin = await _findEmbeddedFfmpegBin();
    if (bin != null) {

      try {
        final r = await Process.run(bin, ['-hide_banner', '-filters'], environment: {'LD_LIBRARY_PATH': File(bin).parent.path});
        final fOut = '${r.stdout}\n${r.stderr}';
        for (final fname in ['scale_vulkan', 'nlmeans_vulkan', 'gblur_vulkan', 'cas', 'zscale', 'hqdn3d', 'bwdif']) {
          if (fOut.contains(fname)) fSet.add(fname);
        }
        final parsedFilters = <MapEntry<String, String>>[];
        for (final rawLine in fOut.split('\n')) {
          final line = rawLine.trim();
          final mF = RegExp(r'^[TSC\.]{2,4}\s+([a-zA-Z0-9_]+)\s+[VAN|]+->[VAN|]+\s+(.*)').firstMatch(line);
          if (mF != null) {
            final fName = mF.group(1)!.trim();
            final fDesc = mF.group(2)!.trim();
            if (fName.isNotEmpty) parsedFilters.add(MapEntry(fName, fDesc));
          }
        }
        if (parsedFilters.isNotEmpty) {
          allFfmpegFilters = parsedFilters;
        }
      } catch (_) {}
      try {
        final re = await Process.run(bin, ['-hide_banner', '-encoders'], environment: {'LD_LIBRARY_PATH': File(bin).parent.path});
        final eOut = '${re.stdout}\n${re.stderr}';
        final mainVSet = found.map((e) => e.split(' ').first).toSet();
        const mainASet = {'copy', 'aac', 'libopus', 'eac3', 'ac3', 'flac', 'alac', 'libmp3lame', 'vorbis', 'dts', 'pcm_s16le', 'pcm_s24le', 'none'};
        final vList = <MapEntry<String, String>>[];
        final aList = <MapEntry<String, String>>[];
        for (final rawLine in eOut.split('\n')) {
          final line = rawLine.trim();
          final mE = RegExp(r'^([VA])[FSXBD\.]{5}\s+([a-zA-Z0-9_\-]+)\s+(.*)').firstMatch(line);
          if (mE != null) {
            final kind = mE.group(1)!;
            final encName = mE.group(2)!.trim();
            final encDesc = mE.group(3)!.trim();
            if (kind == 'V' && !mainVSet.contains(encName)) {
              vList.add(MapEntry(encName, encDesc));
            } else if (kind == 'A' && !mainASet.contains(encName)) {
              aList.add(MapEntry(encName, encDesc));
            }
          }
        }
        if (vList.isNotEmpty) extraVideoEncoders = vList;
        if (aList.isNotEmpty) extraAudioEncoders = aList;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() { supportedFilters = fSet; availableVideoCodecs = found; });
  }

  void _resetAllFields() {
    if (!mounted) return;
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {}
    _cleanTempCache(keepThumb: false);
    setState(() {
      _prepInput = '';
      _prepDir = '';
      imgToolMode = 0;
      inputPath = '';
      thumbPath = '';
      thumbBytes = null;
      mediaDetails = '';
      format = 'mkv';
      isSourceHdr = false;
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
      convertImgPaths = [];
      extractVideoPath = '';
      extractTotalFrames = 0;
      extractFpsMode = 'all';
      extractImgFmt = 'jpg';
      mergeImgPaths = [];
      mergeAudioPath = '';
      mergeFpsPreset = '24';
      mergeFps = '24';
      customMergeFps = false;
      mergeCodec = 'hevc_mediacodec';
      mergeBitDepth = '8';
      _lastFullLog = '';
      _resetKey++;
      cmdCtrl.clear();
      warnings = [];
      progress = 0.0; _syncProgress();
      mediaDurationSec = 0.0;
      statusText = '';
    });
  }

  Future<String> _buildOutputPath() async {
    final dir = await _resolveOutputDir();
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
    final only420 = vc.startsWith('ffv1') || vc.contains('svtav1') || vc.contains('mediacodec') || vc.contains('(vp8)') || vc == 'libvpx' || vc == 'mpeg4' || vc == 'mpeg2video' || vc == 'wmv2' || vc == 'gif' || vc == 'libwebp' || vc == 'apng';
    final only8Bit = vc.startsWith('ffv1') || vc.contains('h264_mediacodec') || vc.contains('av1_mediacodec') || vc.contains('(vp8)') || vc == 'libvpx' || vc == 'mpeg4' || vc == 'mpeg2video' || vc == 'wmv2' || vc == 'gif' || vc == 'libwebp' || vc == 'apng';
    if (only420 && chroma != '420') chroma = '420';
    if (only8Bit && bitDepth == '10') bitDepth = '8';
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
    if (vc.contains('libx264') && bitDepth == '10') {
      w.add(ar
          ? '⚠️ بعض الهواتف ومشغلات النظام لا تدعم تشغيل فيديو H.264 بعمق 10-bit؛ استخدم مشغل VLC أو MPV أو MX Player لتشغيله.'
          : '⚠️ Some phones and stock players do not support 10-bit H.264 playback; use VLC, MPV, or MX Player to play it.');
    }
    return w;
  }

  Future<void> _refreshCommand() async {
    final hwWarns = _computeHardwareWarnings();
    if (inputPath.isEmpty) {
      final probeCmd = RustCoreBridge.buildCommand({
        'input_path': 'input.mp4',
        'output_path': 'output.$format',
        'format': format,
        'video_codec': videoCodec,
        'crf': '',
        'video_bitrate': '',
        'fps': '',
        'preset': '',
        'bit_depth': bitDepth,
        'chroma': chroma,
        'extra_video_args': '',
        'trim_start': '',
        'trim_end': '',
        'audio_codec': audioCodec,
        'audio_bitrate': '',
        'audio_channels': '',
        'sample_rate': '',
        'volume_db': '',
        'loudnorm': false,
        'sub_path': '',
        'sub_mode': 0,
        'sub_font_size': '',
        'sub_color': '',
        'sub_delay': '',
        'sub_lang': '',
        'vf_chain': '',
        'af_chain': '',
        'extra_global_args': '',
        'is_arabic': ar,
      });
      final compatWarns = probeCmd.warnings;
      setState(() => warnings = [...hwWarns, ...compatWarns]);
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
      'fonts_dir': fontsDir,
      'selected_sub_tracks': (selectedSubTracks.toList()..sort()),
      'vf_chain': vfChain,
      'af_chain': afChain,
      'extra_global_args': extraGlobal,
      'is_arabic': ar,
    });
    String finalCmd = res.preview;
    final inLow = inputPath.toLowerCase();
    final hasMovText = inLow.endsWith('.mp4') || inLow.endsWith('.m4v') || inLow.endsWith('.mov') || subTracks.any((t) => t.toLowerCase().contains('mov_text'));
    if (finalCmd.trimRight().endsWith('.mkv"') && hasMovText && finalCmd.contains('-c:s copy')) {
      finalCmd = finalCmd.replaceAll('-c:s copy', '-c:s srt');
    }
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
    final convertsToSdr = finalCmd.contains('tonemap') || finalCmd.contains('t=bt709');
    final wantsHdr = (isSourceHdr || finalCmd.contains('smpte2084')) && !convertsToSdr;
    if (convertsToSdr && !finalCmd.contains('-color_primaries')) {
      final lastQuote = finalCmd.lastIndexOf(' "');
      if (lastQuote > 0) {
        const sdrFlags = ' -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv';
        finalCmd = '${finalCmd.substring(0, lastQuote)}$sdrFlags${finalCmd.substring(lastQuote)}';
      }
    } else if (wantsHdr && finalCmd.contains('hevc_mediacodec') && !finalCmd.contains('-color_primaries')) {
      final lastQuote = finalCmd.lastIndexOf(' "');
      if (lastQuote > 0) {
        final hdrFlags = ' -color_primaries bt2020 -color_trc smpte2084 -colorspace bt2020nc -color_range tv'
            '${finalCmd.contains("-bsf:v") ? "" : " -bsf:v hevc_metadata=colour_primaries=9:transfer_characteristics=16:matrix_coefficients=9:video_full_range_flag=0"}';
        finalCmd = '${finalCmd.substring(0, lastQuote)}$hdrFlags${finalCmd.substring(lastQuote)}';
      }
    }
    setState(() {
      cmdCtrl.text = finalCmd;
      warnings = [...hwWarns, ...res.warnings, ...extraWarns];
    });
  }

  Future<void> _pickInputFile() async {
    String? pickedPath;
    try { const ch = MethodChannel('ffmpeg_studio/native'); pickedPath = await ch.invokeMethod<String>('pickFileDirect'); } catch (_) {}
    if (pickedPath != null && pickedPath.isNotEmpty) {
      bool canRead = false;
      try {
        final raf = await File(pickedPath).open();
        await raf.close();
        canRead = true;
      } catch (_) {}
      if (!canRead) {
        try {
          final res = await FilePicker.platform.pickFiles(allowMultiple: false);
          if (res != null && res.files.single.path != null) {
            pickedPath = res.files.single.path;
          }
        } catch (_) {}
      }
    }
    if (pickedPath != null && pickedPath.isNotEmpty) {
      final path = pickedPath;
      setState(() {
        inputPath = path;
        isSourceHdr = false;
        thumbPath = '';
        thumbBytes = null;
      thumbBytes = null;
        _prepInput = '';
        _prepDir = '';
          isRunning = false;
        progress = 0.0; _syncProgress();
        statusText = '';
        mediaDetails = ar ? '⏳ جاري قراءة معلومات الملف...' : '⏳ Probing media info...';
      });
      await _refreshCommand();

      final double szMb = (await File(path).length()) / 1048576.0;
      final binPath = await _findEmbeddedFfmpegBin();
      if (binPath != null) {
        (() async {
          try {
            final res = await Process.run(binPath, ['-hide_banner', '-i', path], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
            final pOut = '${res.stdout}\n${res.stderr}';
            final bool hasVideo = pOut.contains('Video:');
            final bool detectedHdr = pOut.toLowerCase().contains('smpte2084') || pOut.toLowerCase().contains('bt2020');
            double dur = 0.0;
            final durMatch = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
            if (durMatch != null) dur = (int.parse(durMatch.group(1)!) * 3600) + (int.parse(durMatch.group(2)!) * 60) + (double.tryParse(durMatch.group(3)!) ?? 0.0);
            detectedVideoHeight = 0;
            final streamLines = <String>[], foundAudio = <String>[], foundSubs = <String>[];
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
                  final vInfo = tLine.split(': Video:').last.trim();
                  streamLines.add('🎬 Video: $vInfo');
                  final dimMatch = RegExp(r'\b(\d{3,4})x(\d{3,4})\b').firstMatch(vInfo);
                  if (dimMatch != null) {
                    detectedVideoHeight = int.tryParse(dimMatch.group(2)!) ?? detectedVideoHeight;
                  }
                }
              }
            }
            final defSub = foundSubs.indexWhere((e) => e.toLowerCase().contains('(default)'));
            if (!mounted) return;
            setState(() {
              audioTracks = foundAudio; selectedAudioTracks = foundAudio.isNotEmpty ? {0} : {};
              subTracks = foundSubs; selectedSubTracks = foundSubs.isNotEmpty ? {defSub >= 0 ? defSub : 0} : {};
              showSubTracksDropdown = foundSubs.isNotEmpty; embeddedSubMode = 'default'; embeddedSubIndex = defSub >= 0 ? defSub : 0;
              isSourceHdr = detectedHdr;
              mediaDurationSec = dur;
              final vidLine = streamLines.firstWhere((l) => l.contains('Video:'), orElse: () => '');
              final fpsProbeM = RegExp(r'([\d.]+)\s*fps').firstMatch(vidLine);
              mediaSourceFps = fpsProbeM != null ? (double.tryParse(fpsProbeM.group(1)!) ?? 0.0) : 0.0;
              mediaDetails = ['${ar ? "الحجم" : "Size"}: ${szMb.toStringAsFixed(1)} MB | ${ar ? "المدة" : "Duration"}: ${(dur ~/ 60).toString().padLeft(2, '0')}:${(dur.toInt() % 60).toString().padLeft(2, '0')}', ...streamLines].join('\n');
            });
            await _refreshCommand();
            if (hasVideo) {
              final tmp = await getTemporaryDirectory();
              final outThumb = '${tmp.path}/preview_${DateTime.now().millisecondsSinceEpoch}.jpg';
              final seekSec = dur > 4 ? (dur * 0.25).toStringAsFixed(1) : '0';
              await Process.run(binPath, ['-y', '-ss', seekSec, '-i', path, '-vf', 'scale=-2:720', '-frames:v', '1', '-q:v', '2', outThumb], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
              final fThumb = File(outThumb);
              if (await fThumb.exists()) {
                final bytes = await fThumb.readAsBytes();
                try { await fThumb.delete(); } catch (_) {}
                if (mounted) setState(() { thumbPath = outThumb; thumbBytes = bytes; });
              }
            }

          } catch (_) {}
        })();
      }
    }
  }

  void _showAppSettingsDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.settings_outlined),
            const SizedBox(width: 8),
            Text(ar ? 'الإعدادات' : 'Settings', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(ar ? 'اللغة' : 'Language'),
                  subtitle: Text(ar ? 'العربية (التبديل إلى English)' : 'English (Switch to العربية)'),
                  onTap: () { Navigator.pop(ctx); widget.onToggleLang(); },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                  title: Text(ar ? 'الوضع الداكن' : 'Dark Mode'),
                  subtitle: Text(isDark ? (ar ? 'مفعّل (التبديل للوضع الفاتح)' : 'Enabled (Switch to Light)') : (ar ? 'معطّل (التبديل للوضع الداكن)' : 'Disabled (Switch to Dark)')),
                  onTap: () { Navigator.pop(ctx); widget.onToggleTheme(); },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(ar ? 'سجل الأخطاء والعمليات' : 'Error & Process Logs'),
                  subtitle: Text(ar ? 'عرض تفاصيل آخر عملية تحويل' : 'View last FFmpeg execution output'),
                  onTap: () { Navigator.pop(ctx); _showErrorDialog(_lastFullLog, isFullLog: true); },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.refresh),
                  title: Text(ar ? 'إعادة ضبط الخيارات' : 'Reset Options'),
                  subtitle: Text(ar ? 'إرجاع جميع خيارات التحويل للوضع الافتراضي' : 'Restore default conversion options'),
                  onTap: () { Navigator.pop(ctx); _resetAllFields(); },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(ar ? 'مجلد الإخراج المخصص' : 'Custom Output Folder'), subtitle: Directionality(textDirection: TextDirection.ltr, child: Text(customOutputDir.isEmpty ? 'Download/FFmpegStudio' : customOutputDir, maxLines: 1, overflow: TextOverflow.ellipsis)), onTap: () { Navigator.pop(ctx); _showCustomOutputFolderDialog(); }), const Divider(height: 1), ListTile(leading: const Icon(Icons.info_outline), title: Text(ar ? 'حول التطبيق والرخصة' : 'About & License'),
                  subtitle: const Text('FFmpeg Studio Mobile • GNU GPL v3.0'),
                  onTap: () { Navigator.pop(ctx); _showAboutAndLicenseDialog(); },
                ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'إغلاق' : 'Close')),
        ],
      ),
    );
  }


  Future<void> _loadSavedOutputDir() async {
    try {
      final f = File('${(await getApplicationSupportDirectory()).path}/saved_output_dir.txt');
      if (await f.exists() && mounted) { final val = (await f.readAsString()).trim(); setState(() => customOutputDir = val); _refreshCommand(); }
    } catch (_) {}
  }

  Future<void> _saveCustomOutputDir(String d) async {
    try {
      final f = File('${(await getApplicationSupportDirectory()).path}/saved_output_dir.txt');
      d.isEmpty ? (await f.exists() ? await f.delete() : null) : await f.writeAsString(d);
    } catch (_) {}
    if (mounted) { setState(() => customOutputDir = d); await _refreshCommand(); }
  }

  Future<Directory> _resolveOutputDir() async {
    final d = customOutputDir.isNotEmpty ? Directory(customOutputDir) : (Platform.isAndroid ? Directory('/storage/emulated/0/Download/FFmpegStudio') : await getApplicationDocumentsDirectory());
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  void _showCustomOutputFolderDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ar ? 'مجلد الإخراج المخصص' : 'Custom Output Folder'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Directionality(textDirection: TextDirection.ltr, child: Text(customOutputDir.isEmpty ? '/storage/emulated/0/Download/FFmpegStudio' : customOutputDir, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: () async { final p = await FilePicker.platform.getDirectoryPath(); if (p != null && p.isNotEmpty) { await _saveCustomOutputDir(p); if (ctx.mounted) Navigator.pop(ctx); } }, icon: const Icon(Icons.folder_open), label: Text(ar ? 'اختر مجلداً مخصصاً...' : 'Choose Folder...')),
          if (customOutputDir.isNotEmpty) ...[const SizedBox(height: 8), OutlinedButton.icon(onPressed: () async { await _saveCustomOutputDir(''); if (ctx.mounted) Navigator.pop(ctx); }, icon: const Icon(Icons.restore), label: Text(ar ? 'إرجاع للافتراضي' : 'Reset Default'))],
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'إغلاق' : 'Close'))],
      ),
    );
  }

  void _showAboutAndLicenseDialog() {
    const gplSummary = '''GNU GENERAL PUBLIC LICENSE
Version 3, 29 June 2007

Copyright (C) 2026 Alsawagh8 — FFmpeg Studio Mobile

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

FFmpeg Notice:
This application bundles unmodified FFmpeg libraries (libavcodec, libavformat, libavfilter, libavutil, libswscale, libswresample) licensed under the GNU GPL v3.0 / LGPL v2.1+.
Full source code & license text:
https://https://github.comAlsawagh8/ffmpeg-studio-mobile''';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.verified_user_outlined, color: Colors.teal),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ar ? 'حول التطبيق والرخصة' : 'About & License',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FFmpeg Studio Mobile — v1.0.12',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(height: 8),
                Text(
                  ar
                      ? 'استوديو متكامل وسريع لتحويل وضغط الفيديو والصوت والترجمة والصور محلياً على جهازك باستخدام FFmpeg والتسريع العتادي (MediaCodec & Vulkan) دون رفع أي ملفات للإنترنت.'
                      : 'A fast, full-featured FFmpeg & hardware-accelerated (MediaCodec & Vulkan) media studio that processes all files 100% locally on your device.',
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: SelectableText(
                      gplSummary,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5, height: 1.4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              showLicensePage(
                context: context,
                applicationName: 'FFmpeg Studio Mobile',
                applicationVersion: 'v1.0.12',
                applicationLegalese: '© 2026 Alsawagh8 — Licensed under GNU GPL v3.0',
              );
            },
            child: Text(ar ? 'تراخيص الحزم المفتوحة' : 'Open-Source Licenses'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ar ? 'إغلاق' : 'Close'),
          ),
        ],
      ),
    );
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

  void _triggerSubAndFontsPrepare() {
    final targetIdx = selectedSubTracks.isNotEmpty ? (selectedSubTracks.toList()..sort()).first : 0;
    final prepSig = '$inputPath|$targetIdx';
    if (subMode != 1 || inputPath.isEmpty || _prepInput == prepSig) return;
    _prepInput = prepSig;
    _prepFuture = () async {
      try {
        final binPath = await _findEmbeddedFfmpegBin();
        if (binPath == null) return;
        final dirPath = _prepDir.isNotEmpty ? _prepDir : '${(await getTemporaryDirectory()).path}/subprep_${DateTime.now().millisecondsSinceEpoch}';
        final dir = Directory(dirPath);
        if (!await dir.exists()) await dir.create(recursive: true);
        if (subTracks.isNotEmpty) {
          await Process.run(
            binPath,
            ['-y', '-dump_attachment:t', '', '-i', inputPath, '-map', '0:s:$targetIdx', '${dir.path}/sub_$targetIdx.ass'],
            workingDirectory: dir.path,
            environment: {'LD_LIBRARY_PATH': File(binPath).parent.path},
          );
        }
        _prepDir = dir.path;
      } catch (_) {}
    }();
  }

  int _countFontsInDir(String path) {
    try {
      final d = Directory(path);
      if (!d.existsSync()) return 0;
      int c = 0;
      for (final ent in d.listSync(recursive: true, followLinks: false)) {
        if (ent is File) {
          final low = ent.path.toLowerCase();
          if (low.endsWith('.ttf') || low.endsWith('.otf') || low.endsWith('.ttc')) c++;
        }
      }
      return c;
    } catch (_) { return 0; }
  }

  Future<void> _loadSavedFontsDir() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/saved_fonts_dir.txt');
      if (await f.exists()) {
        final saved = (await f.readAsString()).trim();
        if (saved.isNotEmpty && mounted) {
          final cnt = _countFontsInDir(saved);
          setState(() { fontsDir = saved; fontsCount = cnt; });
          await _writeFontconfigFile(saved);
          _refreshCommand();
        }
      }
    } catch (_) {}
  }

  Future<void> _writeFontconfigFile(String customDir, {String extraAttachDir = '', String activeSubFile = ''}) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final cacheDir = Directory('${dir.path}/fc_cache');
      if (!await cacheDir.exists()) await cacheDir.create(recursive: true);
      final fc = File('${dir.path}/fonts.conf');
      String effectiveCustomDir = customDir;
      final subToScan = activeSubFile.isNotEmpty ? activeSubFile : subPath;
      if (customDir.isNotEmpty && fontsCount > 80 && subToScan.isNotEmpty) {
        try {
          final subTxt = await File(subToScan).readAsString();
          final needed = <String>{};
          for (final m in RegExp(r'^Style:\s*[^,]+,([^,]+),', multiLine: true).allMatches(subTxt)) {
            needed.add(m.group(1)!.trim().toLowerCase());
          }
          for (final m in RegExp(r'\\fn([^\\}]+)').allMatches(subTxt)) {
            needed.add(m.group(1)!.trim().toLowerCase());
          }
          if (needed.isNotEmpty) {
            final slimDir = Directory('${dir.path}/slim_fonts');
            if (await slimDir.exists()) await slimDir.delete(recursive: true);
            await slimDir.create(recursive: true);
            for (final ent in Directory(customDir).listSync(recursive: true, followLinks: false).whereType<File>()) {
              final bn = ent.path.split('/').last.toLowerCase();
              if (needed.any((n) => bn.contains(n.replaceAll(' ', '')) || bn.contains(n))) {
                try { await Link('${slimDir.path}/${ent.path.split('/').last}').create(ent.path); } catch (_) {}
              }
            }
            if (slimDir.listSync().isNotEmpty) effectiveCustomDir = slimDir.path;
          }
        } catch (_) {}
      }
      final extra1 = effectiveCustomDir.isNotEmpty ? '  <dir>$effectiveCustomDir</dir>\n' : '';
      final extra2 = extraAttachDir.isNotEmpty ? '  <dir>$extraAttachDir</dir>\n' : '';
      await fc.writeAsString(
        '<?xml version="1.0"?>\n'
        '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n'
        '<fontconfig>\n'
        '  <dir>/system/fonts</dir>\n'
        '$extra1$extra2'
        '  <cachedir>${cacheDir.path}</cachedir>\n'
        '  <rescan><int>86400</int></rescan>\n'
        '</fontconfig>\n',
      );

    } catch (_) {}
  }

  Future<void> _saveFontsDir(String path) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/saved_fonts_dir.txt');
      await f.writeAsString(path);
      await _writeFontconfigFile(path);
    } catch (_) {}
  }

  Future<void> _pickFontsFolderNative() async {
    if (Platform.isAndroid) {
      const ch = MethodChannel('ffmpeg_studio/native');
      final ok = await ch.invokeMethod<bool>('checkAllFilesAccess') ?? false;
      if (!ok) {
        if (!mounted) return;
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(ar ? 'صلاحية الوصول للملفات' : 'All Files Access'),
            content: Text(ar
                ? 'لقراءة مجلد خطوطك الدائم (TTF/OTF) مباشرةً دون نسخه كما في مشغلات الفيديو، يرجى تفعيل خيار «السماح بالوصول لإدارة جميع الملفات» لمرة واحدة فقط.'
                : 'To read your fonts folder directly without copying files, please enable "Allow access to manage all files" once.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ar ? 'إلغاء' : 'Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ar ? 'فتح الإعدادات' : 'Open Settings')),
            ],
          ),
        );
        if (go == true) await ch.invokeMethod('requestAllFilesAccess');
        return;
      }
    }
    if (!mounted) return;
    String curPath = fontsDir.isNotEmpty && Directory(fontsDir).existsSync() ? fontsDir : '/storage/emulated/0';
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          List<Directory> subDirs = [];
          int localFonts = 0;
          try {
            final d = Directory(curPath);
            for (final e in d.listSync(followLinks: false)) {
              if (e is Directory && !e.path.split('/').last.startsWith('.')) {
                subDirs.add(e);
              } else if (e is File) {
                final low = e.path.toLowerCase();
                if (low.endsWith('.ttf') || low.endsWith('.otf') || low.endsWith('.ttc')) localFonts++;
              }
            }
            subDirs.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
          } catch (_) {}
          return AlertDialog(
            title: Text(ar ? 'اختر مجلد الخطوط الدائم' : 'Select ASS Fonts Folder'),
            content: SizedBox(
              width: double.maxFinite,
              height: 360,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text('$curPath ($localFonts fonts)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (curPath != '/storage/emulated/0' && curPath != '/')
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.arrow_upward),
                      title: Text(ar ? 'المجلد السابق (..)' : 'Parent Folder (..)'),
                      onTap: () => setSt(() => curPath = Directory(curPath).parent.path),
                    ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: subDirs.length,
                      itemBuilder: (_, i) {
                        final name = subDirs[i].path.split('/').last;
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.folder, color: Colors.amber),
                          title: Directionality(textDirection: TextDirection.ltr, child: Text(name)),
                          onTap: () => setSt(() => curPath = subDirs[i].path),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'إلغاء' : 'Cancel')),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, curPath),
                icon: const Icon(Icons.check),
                label: Text(ar ? 'اختيار هذا المجلد' : 'Select This Folder'),
              ),
            ],
          );
        },
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      final cnt = _countFontsInDir(picked);
      setState(() { fontsDir = picked; fontsCount = cnt; });
      await _saveFontsDir(picked);
      _refreshCommand();
    }
  }

  Future<void> _setKeepScreenOn(bool on) async {
    if (!Platform.isAndroid) return;
    try {
      const ch = MethodChannel('ffmpeg_studio/native');
      await ch.invokeMethod('keepScreenOn', {'on': on});
    } catch (_) {}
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
    String cmd = raw.startsWith('ffmpeg ') ? raw.substring(7) : raw;
    final int myGen = ++_runGen;
    setState(() { isRunning = true; _cancelRequested = false; progress = 0.0; _syncProgress(); statusText = '0.0%'; _syncProgress(); });
    await _setKeepScreenOn(true);

    Future<String> fixArabicSubForBurn(String srcSubPath) async {
      try {
        final f = File(srcSubPath);
        if (!await f.exists()) return srcSubPath;
        final content = await f.readAsString();
        if (!RegExp(r'[\u0600-\u06FF]').hasMatch(content)) return srcSubPath;
        final isAss = srcSubPath.toLowerCase().endsWith('.ass') || srcSubPath.toLowerCase().endsWith('.ssa');
        String fixLine(String line) {
          if (!RegExp(r'[\u0600-\u06FF]').hasMatch(line)) return line;
          final cleaned = line.replaceAll('\u202B', '').replaceAll('\u202C', '').replaceAll('\u200F', '').replaceAll('\u202A', '');
          final leadMatch = RegExp(r'^((?:\{[^}]*\}|<[^>]*>|\s)+)').firstMatch(cleaned);
          final lead = leadMatch?.group(1) ?? '';
          final afterLead = cleaned.substring(lead.length);
          final trailMatch = RegExp(r'((?:\{[^}]*\}|<[^>]*>|\s)+)$').firstMatch(afterLead);
          final trail = trailMatch?.group(1) ?? '';
          String core = afterLead.substring(0, afterLead.length - trail.length);
          if (core.isEmpty) return cleaned;
          final legacyPunct = RegExp(r'^([!?؟،,\.;:…\*\-"\x27]+\s*)([\u0600-\u06FF].*)$').firstMatch(core);
          if (legacyPunct != null) {
            final pMarks = legacyPunct.group(1)!.trim().split('').reversed.join();
            core = '${legacyPunct.group(2)}$pMarks';
          }
          return '$lead\u202B\u200F$core\u200F\u202C$trail';
        }
        final outLines = content.split('\n').map((rawLine) {
          final line = rawLine.replaceAll('\r', '');
          if (isAss) {
            if (line.startsWith('Style:')) {
              final sp = line.split(',');
              if (sp.length >= 23) {
                sp[sp.length - 1] = '178';
                return sp.join(',');
              }
              return line;
            }
            if (!line.startsWith('Dialogue:')) return line;
            final parts = line.split(',');
            if (parts.length < 10) return line;
            final txt = parts.sublist(9).join(',');
            final fixedTxt = txt.split(RegExp(r'\\[Nn]')).map(fixLine).join(r'\N');
            return '${parts.sublist(0, 9).join(',')},$fixedTxt';
          } else {
            if (line.trim().isEmpty || RegExp(r'^\d+$').hasMatch(line.trim()) || line.contains('-->')) return line;
            return fixLine(line);
          }
        }).join('\n');
        final tmpDir = await getTemporaryDirectory();
        final ext = isAss ? 'ass' : 'srt';
        final outFile = File('${tmpDir.path}/ar_burn_${DateTime.now().millisecondsSinceEpoch}.$ext');
        await outFile.writeAsString(outLines, flush: true);
        return outFile.path;
      } catch (_) {
        return srcSubPath;
      }
    }

    final embMatch = RegExp(r'__EMB_SUB_(\d+)__').firstMatch(cmd);
    if (embMatch != null && inputPath.isNotEmpty) {
      final si = embMatch.group(1)!;
      if (_prepInput != inputPath) _triggerSubAndFontsPrepare();
      if (_prepFuture != null) await _prepFuture;
      final readySub = '$_prepDir/sub_$si.ass';
      if (await File(readySub).exists()) {
        await _writeFontconfigFile(fontsDir, extraAttachDir: _prepDir, activeSubFile: readySub);
        final fixedSub = await fixArabicSubForBurn(readySub);
        final escPath = fixedSub.replaceAll('\\', '/').replaceAll(':', '\\:').replaceAll("'", "\\'");
        cmd = cmd.replaceAll('__EMB_SUB_${si}__', escPath);
      } else {
        final escIn = inputPath.replaceAll('\\', '/').replaceAll(':', '\\:').replaceAll("'", "\\'");
        cmd = cmd.replaceAll("'__EMB_SUB_${si}__'", "'$escIn':si=$si");
      }
    } else if (subMode == 1 && subPath.isNotEmpty && cmd.contains('subtitles=')) {
      await _writeFontconfigFile(fontsDir, activeSubFile: subPath);
      final fixedExtSub = await fixArabicSubForBurn(subPath);
      if (fixedExtSub != subPath) {
        final oldEsc = subPath.replaceAll('\\', '/').replaceAll(':', '\\:').replaceAll("'", "\\'");
        final newEsc = fixedExtSub.replaceAll('\\', '/').replaceAll(':', '\\:').replaceAll("'", "\\'");
        cmd = cmd.replaceFirst(oldEsc, newEsc);
      }
    }

    if (imgToolMode == 0 && convertImgPaths.length > 1 && cmdCtrl.text.contains(convertImgPaths.first)) {
      final rootDir = await _resolveOutputDir();
      if (!await rootDir.exists()) await rootDir.create(recursive: true);
      final now = DateTime.now();
      final stamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final albumName = 'Batch_${imgFormat.toUpperCase()}_$stamp';
      final batchDir = Directory('${rootDir.path}/$albumName');
      if (!await batchDir.exists()) await batchDir.create(recursive: true);
      final supDir = await getApplicationSupportDirectory();
      final fcFile = File('${supDir.path}/fonts.conf');
      if (!await fcFile.exists()) await _writeFontconfigFile(fontsDir);
      final envMap = {'LD_LIBRARY_PATH': File(binPath).parent.path, 'FONTCONFIG_FILE': fcFile.path, 'FONTCONFIG_PATH': supDir.path, 'XDG_CACHE_HOME': supDir.path};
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
      final vArgsList = _splitArgs(vArgs);
      final totalImgs = convertImgPaths.length;
      final usedNames = <String>{};
      final batchLog = StringBuffer();
      int successCount = 0;
      for (int idx = 0; idx < totalImgs; idx++) {
        if (!mounted || myGen != _runGen || _cancelRequested) break;
        final src = convertImgPaths[idx];
        var base = src.split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
        if (usedNames.contains(base.toLowerCase())) {
          base = '${base}_${idx + 1}';
        }
        usedNames.add(base.toLowerCase());
        final out = '${batchDir.path}/${base}_studio.$imgFormat';
        if (mounted && myGen == _runGen) {
          final pct = ((idx / totalImgs) * 100).toStringAsFixed(1);
          setState(() {
            progress = idx / totalImgs; _syncProgress();
            statusText = '${idx + 1} / $totalImgs • $pct%';
          });
        }
        final proc = await Process.start(binPath, ['-y', '-i', src, ...vArgsList, out], environment: envMap);
        _activeProcess = proc;
        proc.stdout.drain();
        proc.stderr.transform(const SystemEncoding().decoder).listen((c) => batchLog.write(c));
        final code = await proc.exitCode;
        _activeProcess = null;
        if (code == 0) {
          successCount++;
          _scanMediaFile('"$out"');
        }
      }
      await _setKeepScreenOn(false);
      await _cleanTempCache(keepThumb: true);
      if (!mounted || myGen != _runGen) return;
      setState(() {
        isRunning = false;
        _lastFullLog = batchLog.toString();
        if (_cancelRequested) {
          statusText = ar ? '⏹️ تم الإيقاف ($successCount/$totalImgs)' : '⏹️ Stopped ($successCount/$totalImgs)';
        } else if (successCount > 0) {
          progress = 1.0; _syncProgress();
          statusText = ar ? '✅ اكتمل التحويل!' : '✅ Completed!';
        } else {
          statusText = ar ? '❌ فشل التحويل' : '❌ Failed';
        }
      });
      if (!_cancelRequested && successCount > 0 && mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.55), width: 1.5),
            ),
            icon: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 36),
            ),
            title: Text(
              ar ? 'تم تحويل مجموعة الصور بنجاح' : 'Images Converted Successfully',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ar
                      ? 'تم تحويل $successCount من $totalImgs صورة وحفظها في مجلد مستقل داخل الاستوديو:'
                      : 'Converted $successCount of $totalImgs images into a dedicated Gallery folder:',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, height: 1.45),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          albumName,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 13, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ar ? 'حسناً' : 'OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    final logLines = <String>[];
    final logBuf = StringBuffer();
    final baseArgs = _splitArgs(cmd);
    final runArgs = baseArgs.isNotEmpty && baseArgs.first == '-y'
        ? ['-y', '-stats_period', '0.1', '-progress', 'pipe:1', ...baseArgs.sublist(1)]
        : ['-stats_period', '0.1', '-progress', 'pipe:1', ...baseArgs];
    final supDir = await getApplicationSupportDirectory();
    final fcFile = File('${supDir.path}/fonts.conf');
    if (!await fcFile.exists()) await _writeFontconfigFile(fontsDir);
    final proc = await Process.start(binPath, runArgs, environment: {'LD_LIBRARY_PATH': File(binPath).parent.path, 'FONTCONFIG_FILE': fcFile.path, 'FONTCONFIG_PATH': supDir.path, 'XDG_CACHE_HOME': supDir.path});
    _activeProcess = proc;

    String curFps = '', curSpeed = '';
    double targetRatio = 0.0, displayRatio = 0.0;
    int targetFrame = 0, displayFrame = 0;
    final outFps = (fps != 'original' && (double.tryParse(fps) ?? 0) > 0)
        ? (double.tryParse(fps) ?? mediaSourceFps)
        : mediaSourceFps;
    final estTotalFrames = extractTotalFrames > 0
        ? extractTotalFrames
        : ((mediaDurationSec > 0 && outFps > 0) ? (mediaDurationSec * outFps).round() : 0);
    bool finished = false, hasRealStats = false;
    final startMs = DateTime.now().millisecondsSinceEpoch;

    String fmtHm(double totalSec) {
      final s = totalSec < 0 ? 0 : totalSec.floor();
      final h = s ~/ 3600;
      final m = (s % 3600) ~/ 60;
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }

    void updateUi() {
      if (finished || !mounted || myGen != _runGen || _cancelRequested) return;
      final parts = <String>['${(displayRatio * 100).toStringAsFixed(1)}%'];
      if (mediaDurationSec > 0) {
        final curSec = (displayRatio * mediaDurationSec).clamp(0.0, mediaDurationSec);
        parts.add('${fmtHm(curSec)}/${fmtHm(mediaDurationSec)}');
      }
      if (curFps.isNotEmpty) parts.add(curFps);
      if (curSpeed.isNotEmpty) parts.add(curSpeed);
      _syncProgress(displayRatio, parts.join(' • '));
    }

    void parseProgressLine(String line) {
      if (finished) return;
      final eq = line.indexOf('=');
      if (eq <= 0) return;
      final k = line.substring(0, eq).trim();
      final v = line.substring(eq + 1).trim();
      if (k == 'frame') {
        final cf = int.tryParse(v) ?? 0;
        if (cf > targetFrame) {
          targetFrame = cf;
          if (displayFrame == 0) displayFrame = cf;
        }
        if (cmd.contains('_frames/frame_') && extractTotalFrames > 0 && cf > 0) {
          hasRealStats = true;
          targetRatio = (cf / extractTotalFrames).clamp(0.0, 0.999);
        } else if (mediaDurationSec <= 0 && estTotalFrames > 0 && cf > 0) {
          hasRealStats = true;
          targetRatio = (cf / estTotalFrames).clamp(0.0, 0.999);
        }
      } else if (k == 'fps') {
        final fVal = double.tryParse(v) ?? 0.0;
        if (fVal > 0) curFps = '${fVal.toStringAsFixed(1)} fps';
      } else if (k == 'speed') {
        final cleanSpd = v.endsWith('x') ? v.substring(0, v.length - 1).trim() : v;
        final sVal = double.tryParse(cleanSpd) ?? 0.0;
        if (sVal > 0) curSpeed = '${sVal.toStringAsFixed(2)}x';
      } else if (k == 'out_time_us' || k == 'out_time_ms') {
        if (!cmd.contains('_frames/frame_')) {
          final rawUs = int.tryParse(v) ?? 0;
          final sec = rawUs / 1000000.0;
          if (sec > 0 && mediaDurationSec > 0) {
            hasRealStats = true;
            final r = (sec / mediaDurationSec).clamp(0.0, 0.999);
            if (r >= targetRatio) targetRatio = r;
            final elapsedSec = ((DateTime.now().millisecondsSinceEpoch - startMs) / 1000.0).clamp(0.2, 999999.0);
            if (curSpeed.isEmpty) {
              final spd = sec / elapsedSec;
              if (spd > 0) curSpeed = '${spd.toStringAsFixed(2)}x';
            }
          }
        }
      }
    }

    void parseStats(String text) {
      for (final rawLine in text.split(RegExp(r'[\r\n]+'))) {
        if (rawLine.contains('=')) parseProgressLine(rawLine);
      }
    }

    proc.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      if (finished || !mounted || myGen != _runGen || _cancelRequested) return;
      parseProgressLine(line);
    });

    () async {
      while (!finished && mounted && !_cancelRequested && myGen == _runGen) {
        await Future.delayed(const Duration(milliseconds: 150));
        if (finished || !mounted || _cancelRequested || myGen != _runGen) break;
        if (hasRealStats) {
          if (displayFrame < targetFrame) {
            final step = ((targetFrame - displayFrame) * 0.45).ceil().clamp(1, targetFrame - displayFrame);
            displayFrame += step;
          }
          if (cmd.contains('_frames/frame_') && extractTotalFrames > 0) {
            displayRatio = (displayFrame / extractTotalFrames).clamp(0.0, 0.999);
            if (displayFrame > 0 && mounted && !_cancelRequested && myGen == _runGen) {
              final parts = <String>['${(displayRatio * 100).toStringAsFixed(1)}%', '$displayFrame/$extractTotalFrames'];
              if (curFps.isNotEmpty) parts.add(curFps);
              _syncProgress(displayRatio, parts.join(' • '));
            }
            continue;
          }
          if (displayRatio < targetRatio) {
            final diff = targetRatio - displayRatio;
            displayRatio += diff < 0.002 ? diff : (diff * 0.35).clamp(0.0005, 0.025);
            if (displayRatio > targetRatio) displayRatio = targetRatio;
          }
          if (displayRatio > 0 || displayFrame > 0) updateUi();
        }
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
    await _setKeepScreenOn(false);
    await _cleanTempCache(keepThumb: true);
    if (!mounted || myGen != _runGen) return;
    setState(() {
      isRunning = false;
      if (_cancelRequested) { _scanMediaFile(cmd); statusText = ar ? '⏹️ تم الإيقاف' : '⏹️ Stopped'; _syncProgress(null, statusText); }
      else if (code == 0) { _lastFullLog = logBuf.toString(); _scanMediaFile(cmd); _cleanTempCache(keepThumb: false, keepSubPrep: true); progress = 1.0; statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!'; _syncProgress(1.0, statusText); }
      else { statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.'; _syncProgress(null, statusText); _lastFullLog = logBuf.toString(); _showErrorDialog(_extractSmartError(_lastFullLog)); }
    });
  }

  Future<void> _stopEncoding() async {
    if (_cancelRequested) return;
    _cancelRequested = true;
    final stoppingMsg = ar ? '⏳ جاري الإيقاف...' : '⏳ Stopping...';
    setState(() {
      statusText = stoppingMsg;
      _syncProgress(null, stoppingMsg);
    });
    final proc = _activeProcess;
    if (proc != null) {
      try { proc.stdin.writeln('q'); await proc.stdin.flush(); } catch (_) {}
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (_activeProcess == proc) {
          try { proc.kill(ProcessSignal.sigint); } catch (_) {}
        }
      });
    } else {
      setState(() {
        isRunning = false;
        final stoppedMsg = ar ? '⏹️ تم الإيقاف' : '⏹️ Stopped';
        statusText = stoppedMsg;
        _syncProgress(null, stoppedMsg);
      });
    }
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
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            final f = FocusManager.instance.primaryFocus;
            if (f != null && f.hasFocus) f.unfocus();
          },
          child: Scaffold(
          key: ValueKey('app_scaffold_$_resetKey'),
          appBar: AppBar(
            title: const Text('FFmpeg Studio', style: TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: ar ? 'الإعدادات' : 'Settings',
                onPressed: _showAppSettingsDialog,
              ),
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
      ),
    );
  }

  void _autoFixFormatCompatibility() {
    var f = format.toLowerCase();
    var vcL = videoCodec.split(' ').first.toLowerCase();
    var acL = audioCodec.split(' ').first.toLowerCase();
    setState(() {
      if (f == 'gif') {
        videoCodec = 'gif'; vcL = 'gif'; audioCodec = 'none'; acL = 'none';
      } else if (f == 'apng') {
        videoCodec = 'apng'; vcL = 'apng'; audioCodec = 'none'; acL = 'none';
      } else if (f == 'webp') {
        videoCodec = 'libwebp'; vcL = 'libwebp'; audioCodec = 'none'; acL = 'none';
      } else if (f == 'avif') {
        videoCodec = 'libsvtav1'; vcL = 'libsvtav1'; audioCodec = 'none'; acL = 'none';
      } else if (['mp3', 'm4a', 'opus', 'flac', 'wav', 'aiff', 'ogg', 'aac', 'ac3', 'eac3', 'dts', 'wma'].contains(f)) {
        videoCodec = 'none'; vcL = 'none';
        if (f == 'mp3') { audioCodec = 'libmp3lame'; acL = 'libmp3lame'; }
        else if (f == 'm4a' || f == 'aac') { audioCodec = 'aac'; acL = 'aac'; }
        else if (f == 'opus') { audioCodec = 'libopus'; acL = 'libopus'; }
        else if (f == 'flac') { audioCodec = 'flac'; acL = 'flac'; }
        else if (f == 'wav' || f == 'aiff') { audioCodec = 'pcm_s16le'; acL = 'pcm_s16le'; }
        else if (f == 'ogg') { if (!['libopus', 'vorbis', 'flac'].contains(acL)) { audioCodec = 'libopus'; acL = 'libopus'; } }
        else if (f == 'ac3') { audioCodec = 'ac3'; acL = 'ac3'; }
        else if (f == 'eac3') { audioCodec = 'eac3'; acL = 'eac3'; }
        else if (f == 'dts') { audioCodec = 'dts'; acL = 'dts'; }
      } else if (vcL.startsWith('prores')) {
        if (f != 'mov' && f != 'mkv') { format = 'mov'; f = 'mov'; }
        bitDepth = '10';
        chroma = videoCodec.contains('4444') ? '444' : '422';
      } else if (vcL == 'libvpx' || vcL.contains('vp8')) {
        if (f != 'webm' && f != 'mkv') { format = 'webm'; f = 'webm'; }
      } else if (vcL.contains('vp9') || vcL.startsWith('ffv1') || vcL == 'wmv2') {
        if (!['mkv', 'webm', 'avi'].contains(f) || (vcL.startsWith('ffv1') && f == 'webm') || (vcL == 'wmv2' && f == 'webm')) {
          format = 'mkv'; f = 'mkv';
        }
      } else if (f == 'webm') {
        if (!(vcL == 'libvpx' || vcL.contains('vp8') || vcL.contains('vp9') || vcL.contains('av1') || vcL.startsWith('none'))) {
          videoCodec = 'libsvtav1'; vcL = 'libsvtav1'; preset = '6';
        }
      } else if (f == 'mov') {
        if (vcL != 'copy' && !vcL.startsWith('none') && !(vcL.startsWith('prores') || vcL.contains('264') || vcL.contains('265') || vcL.contains('hevc') || vcL == 'mpeg4' || vcL == 'mpeg2video')) {
          format = 'mkv'; f = 'mkv';
        }
      } else if (f == 'ts') {
        if (vcL != 'copy' && !vcL.startsWith('none') && !(vcL.contains('264') || vcL.contains('265') || vcL.contains('hevc') || vcL == 'mpeg2video')) {
          format = 'mkv'; f = 'mkv';
        }
      } else if (f == '3gp' || f == 'flv') {
        if (vcL != 'copy' && !vcL.startsWith('none') && !(vcL.contains('264') || vcL == 'mpeg4')) {
          format = 'mp4'; f = 'mp4';
        }
      } else if (f == 'avi') {
        if (vcL != 'copy' && !vcL.startsWith('none') && !(vcL == 'mpeg4' || vcL == 'mpeg2video' || vcL.contains('264') || vcL == 'wmv2' || vcL.startsWith('ffv1'))) {
          format = 'mkv'; f = 'mkv';
        }
      }

      if (f == 'webm') {
        if (!['libopus', 'opus', 'libvorbis', 'vorbis', 'none'].contains(acL)) { audioCodec = 'libopus'; }
      } else if (f == 'mov') {
        if (!['copy', 'aac', 'alac', 'pcm_s16le', 'pcm_s24le', 'ac3', 'eac3', 'libmp3lame', 'mp3', 'none'].contains(acL)) { audioCodec = 'aac'; }
      } else if (f == 'mp4' || f == 'm4a') {
        if (!['copy', 'aac', 'libmp3lame', 'mp3', 'ac3', 'eac3', 'alac', 'flac', 'libopus', 'opus', 'dts', 'none'].contains(acL)) { audioCodec = 'aac'; }
      } else if (f == 'avi') {
        if (!['copy', 'libmp3lame', 'mp3', 'ac3', 'eac3', 'pcm_s16le', 'pcm_s24le', 'dts', 'none'].contains(acL)) { audioCodec = 'libmp3lame'; }
      } else if (f == 'ts') {
        if (!['copy', 'aac', 'libmp3lame', 'mp3', 'ac3', 'eac3', 'dts', 'none'].contains(acL)) { audioCodec = 'aac'; }
      } else if (f == '3gp' || f == 'flv') {
        if (!['copy', 'aac', 'libmp3lame', 'mp3', 'none'].contains(acL)) { audioCodec = 'aac'; }
      }

      final only8 = vcL.startsWith('ffv1') || vcL.contains('h264_mediacodec') || vcL.contains('av1_mediacodec') || vcL == 'libvpx' || vcL.contains('vp8') || vcL == 'mpeg4' || vcL == 'mpeg2video' || vcL == 'wmv2';
      if (only8 && bitDepth != '8') bitDepth = '8';
      final only420 = vcL.startsWith('ffv1') || vcL.contains('svtav1') || vcL.contains('mediacodec') || only8;
      if (only420 && chroma != '420') chroma = '420';
    });
    _refreshCommand();
  }

  Future<void> _showCodecWarningPopupIfNeeded() async {
    if (!mounted || warnings.isEmpty) return;
    final primaryClr = Theme.of(context).colorScheme.primary;
    final exactMsg = warnings.map((w) => w.replaceFirst(RegExp(r'^⚠️\s*'), '')).join('\n');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: primaryClr.withValues(alpha: 0.55), width: 1.5),
        ),
        titlePadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        title: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primaryClr.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.info_outline_rounded, color: primaryClr, size: 34),
            ),
            const SizedBox(height: 10),
            Text(
              ar ? 'تنبيه توافق الترميز' : 'Codec Compatibility Notice',
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: primaryClr.withValues(alpha: 0.25)),
          ),
          child: Text(
            exactMsg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, height: 1.5),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _autoFixFormatCompatibility();
              },
              icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: Text(
                ar ? 'ضبط تلقائي' : 'Auto-Fix',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralTab() {
    final formatItems = <DropdownMenuItem<String>>[
      DropdownMenuItem<String>(value: '_hdr_v', enabled: false, child: Text(ar ? '── 🎬 صيغ الفيديو ──' : '── 🎬 Video Formats ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
      ...['mkv', 'mp4', 'webm', 'mov', 'avi', 'ts', 'flv', '3gp'].map((f) => DropdownMenuItem(value: f, child: Text(f.toUpperCase()))),
      DropdownMenuItem<String>(value: '_hdr_a', enabled: false, child: Text(ar ? '── 🎵 صيغ الصوت ──' : '── 🎵 Audio Formats ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
      ...['m4a', 'opus', 'mp3', 'flac', 'wav', 'ogg', 'mka', 'ac3', 'aiff'].map((f) => DropdownMenuItem(value: f, child: Text(f.toUpperCase()))),
      DropdownMenuItem<String>(value: '_hdr_i', enabled: false, child: Text(ar ? '── 🎞️ صور متحركة ──' : '── 🎞️ Animated ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
      ...['gif', 'webp', 'apng', 'avif'].map((f) => DropdownMenuItem(value: f, child: Text(f.toUpperCase()))),
    ];
    final cleanFileName = inputPath.isEmpty ? '' : inputPath.split('/').last;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: _pickInputFile,
          icon: const Icon(Icons.upload_file),
          label: Text(ar ? 'اختر ملف' : 'Select File'),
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
          items: formatItems,
          onChanged: (v) {
            if (v != null) {
              setState(() => format = v);
              _refreshCommand();
            }
          },
        ),
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.10,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark ? 0.50 : 0.35,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: Theme.of(context).colorScheme.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    warnings.map((w) => w.replaceFirst(RegExp(r'^⚠️\s*'), '')).join('\n'),
                    style: const TextStyle(fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  onPressed: _autoFixFormatCompatibility,
                  child: Text(ar ? 'ضبط تلقائي' : 'Auto-Fix', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (thumbBytes != null && thumbBytes!.isNotEmpty) ...[
          IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  color: Colors.black,
                  child: Image.memory(thumbBytes!, fit: BoxFit.contain, gaplessPlayback: true),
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
        const SizedBox(height: 8),
        Row(children: [Icon(Icons.folder_special_outlined, size: 17, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 6), Expanded(child: Text(ar ? 'مجلد الإخراج: ${customOutputDir.isEmpty ? "Download/FFmpegStudio" : customOutputDir}' : 'Output: ${customOutputDir.isEmpty ? "Download/FFmpegStudio" : customOutputDir}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)))]),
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

  Future<void> _showFullLibraryPickerDialog({
    required String title,
    required List<MapEntry<String, String>> items,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    String query = '';
    final scrollCtrl = ScrollController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final filtered = query.trim().isEmpty
              ? items
              : items.where((e) => e.key.toLowerCase().contains(query.toLowerCase()) || e.value.toLowerCase().contains(query.toLowerCase())).toList();
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            titlePadding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
            title: Row(
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold))),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: MediaQuery.sizeOf(context).height * 0.55,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, size: 19),
                      hintText: ar ? 'ابحث بالاسم أو الوصف...' : 'Search by name or description...',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (v) => setDlgState(() => query = v),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(child: Text(ar ? 'لا توجد نتائج مطابقة' : 'No matching items'))
                        : Scrollbar(
                            controller: scrollCtrl,
                            thumbVisibility: true,
                            child: ListView.separated(
                              controller: scrollCtrl,
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (_, idx) {
                                final item = filtered[idx];
                                final isSel = currentValue.split(' ').first == item.key;
                                return ListTile(
                                  dense: true,
                                  selected: isSel,
                                  leading: Icon(
                                    isSel ? Icons.check_circle : Icons.extension_outlined,
                                    size: 19,
                                    color: isSel ? Theme.of(context).colorScheme.primary : null,
                                  ),
                                  title: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(item.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                                  ),
                                  subtitle: item.value.isEmpty
                                      ? null
                                      : Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Text(item.value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                                        ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    onSelected(item.key);
                                  },
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    scrollCtrl.dispose();
  }

  Widget _buildVideoTab() {
    final codecs = availableVideoCodecs;
    final isDecomp = decompCodec.isNotEmpty;
    final vcLow = (isDecomp ? decompCodec : videoCodec).toLowerCase();
    final isHwCodec = !isDecomp && vcLow.contains('mediacodec');
    final isAnimOrRaw = vcLow == 'gif' || vcLow == 'libwebp' || vcLow == 'apng' || vcLow.startsWith('ffv1');
    final isLegacyOnly8 = vcLow.contains('(vp8)') || vcLow == 'libvpx' || vcLow == 'mpeg4' || vcLow == 'mpeg2video' || vcLow == 'wmv2' || vcLow == 'gif' || vcLow == 'libwebp' || vcLow == 'apng';
    final allowCrf = !isDecomp && vcLow != 'copy' && !vcLow.startsWith('prores') && !vcLow.startsWith('none') && !isAnimOrRaw;
    final allowBitrate = !isDecomp && vcLow != 'copy' && !vcLow.startsWith('prores') && !vcLow.startsWith('none') && !isAnimOrRaw;
    final allowHighChroma = !isDecomp && !vcLow.contains('svtav1') && !vcLow.contains('mediacodec') && !isLegacyOnly8;
    final allow10Bit = !isDecomp && !vcLow.contains('h264_mediacodec') && !vcLow.contains('av1_mediacodec') && !isLegacyOnly8;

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
    int effHeight = detectedVideoHeight;
    final scaleMatch = RegExp(r'scale=(-?\d+):(-?\d+)').firstMatch(vfChain);
    if (scaleMatch != null) {
      final sw = int.tryParse(scaleMatch.group(1)!) ?? 0;
      final sh = int.tryParse(scaleMatch.group(2)!) ?? 0;
      if (sh > 0) {
        effHeight = sh;
      } else if (sw > 0) {
        effHeight = (sw * 9 / 16).round();
      }
    }

    final List<MapEntry<String, String>> brItems;
    if (effHeight > 0 && effHeight <= 540) {
      brItems = [
        MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
        MapEntry('400k', ar ? '400k — ${isHwCodec ? "جودة منخفضة" : "مضغوط"} (480p)' : '400k — ${isHwCodec ? "Low Quality" : "Compact"} (480p)'),
        MapEntry('600k', ar ? '600k — جودة جيدة (480p)' : '600k — Good Quality (480p)'),
        MapEntry('1000k', ar ? '1000k — جودة عالية (480p)' : '1000k — High Quality (480p)'),
        MapEntry('1500k', ar ? '1500k — جودة عالية جداً (480p)' : '1500k — Very High Quality (480p)'),
        MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
      ];
    } else if (effHeight > 540 && effHeight <= 800) {
      brItems = [
        MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
        MapEntry('700k', ar ? '700k — ${isHwCodec ? "جودة منخفضة" : "مضغوط"} (720p)' : '700k — ${isHwCodec ? "Low Quality" : "Compact"} (720p)'),
        MapEntry('1000k', ar ? '1000k — جودة عالية (720p)' : '1000k — High Quality (720p)'),
        MapEntry('1500k', ar ? '1500k — جودة عالية جداً (720p)' : '1500k — Very High Quality (720p)'),
        MapEntry('2500k', ar ? '2500k — جودة فائقة (720p)' : '2500k — Ultra Quality (720p)'),
        MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
      ];
    } else if (effHeight > 800 && effHeight <= 1200) {
      brItems = [
        MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
        MapEntry('1500k', ar ? '1500k — ${isHwCodec ? "جودة منخفضة" : "مضغوط"} (1080p)' : '1500k — ${isHwCodec ? "Low Quality" : "Compact"} (1080p)'),
        MapEntry('2000k', ar ? '2000k — جودة جيدة (1080p)' : '2000k — Good Quality (1080p)'),
        MapEntry('3000k', ar ? '3000k — جودة عالية (1080p)' : '3000k — High Quality (1080p)'),
        MapEntry('4000k', ar ? '4000k — جودة عالية جداً (1080p)' : '4000k — Very High Quality (1080p)'),
        MapEntry('6000k', ar ? '6000k — جودة فائقة (1080p)' : '6000k — Ultra Quality (1080p)'),
        MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
      ];
    } else if (effHeight > 1200) {
      brItems = [
        MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
        MapEntry('6000k', ar ? '6000k — ${isHwCodec ? "جودة منخفضة" : "مضغوط"} (4K)' : '6000k — ${isHwCodec ? "Low Quality" : "Compact"} (4K)'),
        MapEntry('8000k', ar ? '8000k — جودة جيدة (4K)' : '8000k — Good Quality (4K)'),
        MapEntry('10000k', ar ? '10000k — جودة عالية (4K)' : '10000k — High Quality (4K)'),
        MapEntry('15000k', ar ? '15000k — جودة عالية جداً (4K)' : '15000k — Very High Quality (4K)'),
        MapEntry('25000k', ar ? '25000k — جودة فائقة (4K)' : '25000k — Ultra Quality (4K)'),
        MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
      ];
    } else {
      brItems = [
        MapEntry('', ar ? 'تلقائي (Auto)' : 'Auto'),
        MapEntry('1000k', ar ? '1000k — جودة عالية (720p)' : '1000k — High (720p)'),
        MapEntry('2000k', ar ? '2000k — جودة جيدة (1080p)' : '2000k — Good (1080p)'),
        MapEntry('3000k', ar ? '3000k — جودة عالية (1080p)' : '3000k — High (1080p)'),
        MapEntry('4000k', ar ? '4000k — جودة عالية جداً (1080p)' : '4000k — Very High (1080p)'),
        MapEntry('8000k', ar ? '8000k — جودة جيدة (4K)' : '8000k — Good (4K)'),
        MapEntry('10000k', ar ? '10000k — جودة عالية (4K)' : '10000k — High (4K)'),
        MapEntry('custom', ar ? '✏️ مخصص (Custom)...' : '✏️ Custom...'),
      ];
    }
    if (vBitratePreset.isNotEmpty && !brItems.any((e) => e.key == vBitratePreset)) {
      brItems.insert(brItems.length - 1, MapEntry(vBitratePreset, vBitratePreset));
    }
    final pOpts = _presetOptionsForCodec(videoCodec);
    final hasPresets = pOpts.length > 1;
    if (!pOpts.contains(preset)) preset = '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Builder(builder: (context) {
          final vMenuItems = <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(value: '_hdr_v_main', enabled: false, child: Text(ar ? '── 🎬 الترميزات الأساسية ──' : '── 🎬 Main Codecs ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
            ...codecs.map((c) => DropdownMenuItem(value: c, child: Text(c))),
            if (!codecs.contains(videoCodec) && videoCodec != '_other_v')
              DropdownMenuItem(value: videoCodec, child: Text(videoCodec)),
            DropdownMenuItem<String>(value: '_hdr_v_other', enabled: false, child: Text(ar ? '── 📦 أخرى ──' : '── 📦 Other ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
            DropdownMenuItem<String>(
              value: '_other_v',
              child: Text(ar ? 'أخرى (جميع ترميزات الفيديو في FFmpeg)...' : 'Other (All FFmpeg Video Codecs)...', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
            ),
          ];
          return Opacity(
            opacity: isDecomp ? 0.45 : 1.0,
            child: _StyledDropdown<String>(
              value: videoCodec,
              decoration: InputDecoration(labelText: ar ? 'ترميز الفيديو (-c:v)' : 'Video Codec (-c:v)'),
              items: vMenuItems,
              onChanged: isDecomp ? null : (v) async {
                if (v == '_other_v') {
                  final fallbackV = codecs.where((e) => e != 'copy' && e != 'none').map((e) => MapEntry(e.split(' ').first, e)).toList();
                  await _showFullLibraryPickerDialog(
                    title: ar ? 'جميع ترميزات الفيديو (FFmpeg)' : 'All FFmpeg Video Codecs',
                    items: extraVideoEncoders.isNotEmpty ? extraVideoEncoders : fallbackV,
                    currentValue: videoCodec,
                    onSelected: (picked) async {
                      setState(() { videoCodec = picked; preset = ''; });
                      await _refreshCommand();
                      await _showCodecWarningPopupIfNeeded();
                    },
                  );
                  if (mounted) setState(() {});
                  return;
                }
                if (v != null && !v.startsWith('_hdr_')) {
                  setState(() {
                    videoCodec = v;
                    preset = '';
                    if (v == 'copy' || v.startsWith('prores') || v.startsWith('ffv1')) {
                      crf = '';
                      crfPreset = '';
                      customCrf = false;
                    }
                  });
                  await _refreshCommand();
                  await _showCodecWarningPopupIfNeeded();
                }
              },
            ),
          );
        }),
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
        Builder(builder: (context) {
          final allowBitAndChroma = !isDecomp && vcLow != 'copy' && !vcLow.startsWith('none') && vcLow != 'gif' && vcLow != 'libwebp' && vcLow != 'apng';
          return Opacity(
            opacity: allowBitAndChroma ? 1.0 : 0.45,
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
                  onChanged: allowBitAndChroma ? (v) { if (v != null && (v != '10' || allow10Bit)) { setState(() => bitDepth = v); _refreshCommand(); } } : null,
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
                  onChanged: allowBitAndChroma ? (v) { if (v != null && (v == '420' || allowHighChroma)) { setState(() => chroma = v); _refreshCommand(); } } : null,
                ),
              ),
            ]),
          );
        }),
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
      audioTracks = foundA; subTracks = foundS;
      if (forAudio) showAudioTracksPanel = true;
      if (!forAudio && foundS.isNotEmpty) {
        final defS = foundS.indexWhere((e) => e.toLowerCase().contains('(default)'));
        final idxS = defS >= 0 ? defS : 0;
        embeddedSubMode = 'default'; embeddedSubIndex = idxS;
        selectedSubTracks = {idxS}; showSubTracksDropdown = true;
      }
    });
    await _refreshCommand();
  }

  Widget _buildAudioTab() {
    const aCodecs = ['copy', 'aac', 'libopus', 'eac3', 'ac3', 'flac', 'alac', 'libmp3lame', 'vorbis', 'dts', 'pcm_s16le', 'pcm_s24le', 'none'];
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
    void applyExtractAudioPreset(String mode) {
      String targetFmt = mode;
      String targetCodec = 'copy';
      String targetBr = '';
      if (mode == 'original') {
        targetCodec = 'copy';
        final selIdx = selectedAudioTracks.isNotEmpty ? (selectedAudioTracks.toList()..sort()).first : 0;
        final trackInfo = (selIdx < audioTracks.length ? audioTracks[selIdx] : '').toLowerCase();
        if (trackInfo.contains('opus')) {
          targetFmt = 'opus';
        } else if (trackInfo.contains('mp3')) {
          targetFmt = 'mp3';
        } else if (trackInfo.contains('flac')) {
          targetFmt = 'flac';
        } else if (trackInfo.contains('vorbis')) {
          targetFmt = 'ogg';
        } else if (trackInfo.contains('aac') || trackInfo.contains('alac')) {
          targetFmt = 'm4a';
        } else {
          targetFmt = 'mka';
        }
      } else if (mode == 'mp3') {
        targetFmt = 'mp3';
        targetCodec = 'libmp3lame';
        targetBr = '320k';
      } else if (mode == 'm4a') {
        targetFmt = 'm4a';
        targetCodec = 'aac';
        targetBr = '192k';
      } else if (mode == 'flac') {
        targetFmt = 'flac';
        targetCodec = 'flac';
      } else if (mode == 'opus') {
        targetFmt = 'opus';
        targetCodec = 'libopus';
        targetBr = '160k';
      } else if (mode == 'wav') {
        targetFmt = 'wav';
        targetCodec = 'pcm_s16le';
      }
      setState(() {
        videoCodec = 'none';
        format = targetFmt;
        audioCodec = targetCodec;
        audioBitrate = targetBr;
        subMode = 0;
        embeddedSubMode = 'none';
        selectedSubTracks = {};
      });
      _refreshCommand();
    }

    void showExtractAudioDialog() {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.audiotrack, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ar ? 'استخراج الصوت من الفيديو' : 'Extract Audio from Video',
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ar
                        ? 'اختر صيغة الاستخراج ثم اضغط «بدء التحويل» في الأسفل:'
                        : 'Choose an audio format, then press Start below:',
                    style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      side: BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.5),
                    ),
                    onPressed: () { Navigator.pop(ctx); applyExtractAudioPreset('original'); },
                    icon: const Icon(Icons.bolt, size: 18),
                    label: Text(
                      ar ? 'الترميز الأصلي كما هو (Copy)' : 'Original Codec (Copy)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () { Navigator.pop(ctx); applyExtractAudioPreset('mp3'); }, child: const Text('MP3 (320k)')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () { Navigator.pop(ctx); applyExtractAudioPreset('m4a'); }, child: const Text('M4A (AAC 192k)')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () { Navigator.pop(ctx); applyExtractAudioPreset('flac'); }, child: const Text('FLAC (Lossless)')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () { Navigator.pop(ctx); applyExtractAudioPreset('opus'); }, child: const Text('OPUS (160k)')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () { Navigator.pop(ctx); applyExtractAudioPreset('wav'); }, child: const Text('WAV (PCM)')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'إلغاء' : 'Cancel')),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Builder(builder: (context) {
          final aMenuItems = <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(value: '_hdr_a_main', enabled: false, child: Text(ar ? '── 🎵 الترميزات الأساسية ──' : '── 🎵 Main Codecs ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
            ...aCodecs.map((c) => DropdownMenuItem(value: c, child: Text(c))),
            if (!aCodecs.contains(audioCodec) && audioCodec != '_other_a')
              DropdownMenuItem(value: audioCodec, child: Text(audioCodec)),
            DropdownMenuItem<String>(value: '_hdr_a_other', enabled: false, child: Text(ar ? '── 📦 أخرى ──' : '── 📦 Other ──', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal))),
            DropdownMenuItem<String>(
              value: '_other_a',
              child: Text(ar ? 'أخرى (جميع ترميزات الصوت في FFmpeg)...' : 'Other (All FFmpeg Audio Codecs)...', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
            ),
          ];
          return _StyledDropdown<String>(
            value: audioCodec,
            decoration: InputDecoration(labelText: ar ? 'ترميز الصوت (-c:a)' : 'Audio Codec'),
            items: aMenuItems,
            onChanged: (v) async {
              if (v == '_other_a') {
                final fallbackA = aCodecs.where((e) => e != 'copy' && e != 'none').map((e) => MapEntry(e, e)).toList();
                await _showFullLibraryPickerDialog(
                  title: ar ? 'جميع ترميزات الصوت (FFmpeg)' : 'All FFmpeg Audio Codecs',
                  items: extraAudioEncoders.isNotEmpty ? extraAudioEncoders : fallbackA,
                  currentValue: audioCodec,
                  onSelected: (picked) {
                    setState(() => audioCodec = picked);
                    _refreshCommand();
                  },
                );
                if (mounted) setState(() {});
                return;
              }
              if (v != null && !v.startsWith('_hdr_')) {
                setState(() => audioCodec = v);
                _refreshCommand();
              }
            },
          );
        }),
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
          value: sampleRate,
          labelText: ar ? 'تردد الصوت / الهرتز (-ar)' : 'Sample Rate (-ar)',
          items: [
            DropdownMenuItem(value: '', child: Text(ar ? 'الأصلي (Original)' : 'Original')),
            const DropdownMenuItem(value: '44100', child: Text('44100 Hz (44.1 kHz)')),
            const DropdownMenuItem(value: '48000', child: Text('48000 Hz (48 kHz)')),
            const DropdownMenuItem(value: '96000', child: Text('96000 Hz (96 kHz Hi-Res)')),
            const DropdownMenuItem(value: '192000', child: Text('192000 Hz (192 kHz Studio)')),
          ],
          onChanged: (v) { if (v != null) { setState(() => sampleRate = v); _refreshCommand(); } },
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
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          onPressed: showExtractAudioDialog,
          icon: const Icon(Icons.audio_file_outlined),
          label: Text(ar ? 'استخراج الصوت من الفيديو...' : 'Extract Audio from Video...'),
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
            String? sp;
            if (Platform.isAndroid) {
              try { const ch = MethodChannel('ffmpeg_studio/native'); sp = await ch.invokeMethod<String>('pickFileDirect'); } catch (_) {}
            } else {
              final res = await FilePicker.platform.pickFiles(type: FileType.any, allowCompression: false);
              sp = res?.files.single.path;
            }
            if (sp != null && sp.isNotEmpty) {
              setState(() { subPath = sp!; subMode = 2; });
              _refreshCommand();
            }
          },
          icon: const Icon(Icons.subtitles),
          label: Text(subPath.isEmpty ? (ar ? 'اختر ملف ترجمة (.srt / .ass)' : 'Select Subtitle') : subPath.split('/').last),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _pickFontsFolderNative,
          icon: const Icon(Icons.font_download_outlined),
          label: Text(
            fontsDir.isEmpty
                ? (ar ? 'مجلد الخطوط الدائم (ASS Fonts)' : 'Saved ASS Fonts Folder')
                : '${ar ? "مجلد الخطوط" : "Fonts"}: ${fontsDir.split('/').last} ($fontsCount)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (fontsDir.isNotEmpty) ...[
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(fontsDir, style: const TextStyle(fontSize: 11, color: Colors.teal), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
        const SizedBox(height: 12),
        _StyledDropdown<int>(
          value: subMode,
          labelText: ar ? 'وضع الترجمة' : 'Subtitle Mode',
          items: [
            DropdownMenuItem(value: 2, child: Text(ar ? 'دمج بدون حرق (Softsub - افتراضي)' : 'Soft Subtitle (Softsub)')),
            DropdownMenuItem(value: 1, child: Text(ar ? 'حرق الترجمة (Hardsub)' : 'Burn-in (Hardsub)')),
            DropdownMenuItem(value: 0, child: Text(ar ? 'بدون ترجمة خارجية' : 'No external subtitle')),
          ],
          onChanged: (v) { if (v != null) { setState(() => subMode = v); if (v == 1 && selectedSubTracks.isNotEmpty) _triggerSubAndFontsPrepare(); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: FilledButton.tonal(onPressed: () { setState(() { embeddedSubMode = 'all'; selectedSubTracks = Set<int>.from(List.generate(subTracks.length, (i) => i)); }); if (subMode == 1) _triggerSubAndFontsPrepare(); _refreshCommand(); }, child: Text(ar ? 'كل التراكات' : 'All Tracks', style: const TextStyle(fontSize: 12)))),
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
                              if (subMode == 1 && selectedSubTracks.isNotEmpty) _triggerSubAndFontsPrepare();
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
      return "zscale=w='if(gte(iw,ih),$longEdge,-2)':h='if(gte(iw,ih),-2,$longEdge)':f=lanczos";
    }
    return "zscale=w=$longEdge:h=$shortEdge:f=lanczos";
  }

  Widget _buildFiltersTab() {
    final hasVkScale = useVulkanFilters && supportedFilters.contains('scale_vulkan');
    final hasVkDenoise = useVulkanFilters && supportedFilters.contains('nlmeans_vulkan');
    final hasVkTonemap = useVulkanFilters && supportedFilters.contains('tonemap_vulkan');
    final denoiseFilter = hasVkDenoise
        ? _wrapVulkanFilter('nlmeans_vulkan=s=3.0:p=7:r=15')
        : 'hqdn3d=4.0:3.0:6.0:4.5';
    const stripHdrSideData = 'sidedata=mode=delete:type=MASTERING_DISPLAY_METADATA,sidedata=mode=delete:type=CONTENT_LIGHT_LEVEL';
    final hdrToSdrFast = hasVkTonemap
        ? _wrapVulkanFilter('tonemap_vulkan=tonemap=hable:desat=0:format=nv12') + ',$stripHdrSideData'
        : 'zscale=tin=smpte2084:pin=bt2020:min=bt2020nc:t=bt709:p=bt709:m=bt709:r=tv:f=bilinear,$stripHdrSideData';
    final vkScaleTag = hasVkScale ? ' (Vulkan)' : '';
    final vkDenoiseTag = hasVkDenoise ? ' (Vulkan)' : '';
    final vkHdrTag = hasVkTonemap ? ' (Vulkan)' : '';
    final presets = <String, String>{
      if (ar) 'رفع الدقة إلى HD (720p)$vkScaleTag': _buildScaleFilter(1280, 720)
      else 'Upscale to HD (720p)$vkScaleTag': _buildScaleFilter(1280, 720),
      if (ar) 'رفع الدقة إلى FHD (1080p)$vkScaleTag': _buildScaleFilter(1920, 1080)
      else 'Upscale to FHD (1080p)$vkScaleTag': _buildScaleFilter(1920, 1080),
      if (ar) 'رفع الدقة إلى 4K (2160p)$vkScaleTag': _buildScaleFilter(3840, 2160)
      else 'Upscale to 4K (2160p)$vkScaleTag': _buildScaleFilter(3840, 2160),
      if (ar) 'إزالة التشويش الاحترافية (Denoise)$vkDenoiseTag': denoiseFilter
      else 'Pro Denoise Filter$vkDenoiseTag': denoiseFilter,
      if (ar) 'تصفية وزيادة الحدة والتفاصيل (Sharpen)': 'cas=strength=0.45'
      else 'Sharpen & Detail Enhance (CAS)': 'cas=strength=0.45',
      if (ar) 'تحسين التباين والألوان الذكي (Enhance)': 'eq=contrast=1.06:saturation=1.08:brightness=0.01'
      else 'Smart Contrast & Color Enhance': 'eq=contrast=1.06:saturation=1.08:brightness=0.01',
      if (ar) 'إزالة التشابك وتنعيم الحركة (BWDIF)': 'bwdif=mode=1:parity=-1:deint=0'
      else 'Deinterlace & Smooth Motion (BWDIF)': 'bwdif=mode=1:parity=-1:deint=0',
      if (ar) 'تحويل مساحة الألوان (BT.709)': 'zscale=t=bt709:p=bt709:m=bt709:r=tv'
      else 'Convert Color Space (BT.709)': 'zscale=t=bt709:p=bt709:m=bt709:r=tv',
      if (ar) 'تحويل مساحة الألوان (BT.2020 - نطاق واسع / أفضل لـ 4K)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=bt2020-10:p=bt2020:m=bt2020nc:r=tv'
      else 'Convert Color Space (BT.2020 - Wide Gamut / Best for 4K)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=bt2020-10:p=bt2020:m=bt2020nc:r=tv',
      if (ar) 'تحويل إلى HDR10 القياسي (BT.2020 PQ)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100'
      else 'Convert to HDR10 (BT.2020 PQ)': 'zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100',
      if (ar) 'تحويل HDR إلى SDR طبيعي$vkHdrTag': hdrToSdrFast
      else 'HDR to Natural SDR$vkHdrTag': hdrToSdrFast,
      if (ar) 'تحويل HDR إلى SDR سينمائي (دقة قصوى - بطيء)': 'zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable,zscale=p=bt709:t=bt709:m=bt709:r=tv,sidedata=mode=delete:type=MASTERING_DISPLAY_METADATA,sidedata=mode=delete:type=CONTENT_LIGHT_LEVEL'
      else 'HDR to SDR Cinema (Max Quality - Slow)': 'zscale=t=linear:npl=100,format=gbrpf32le,tonemap=hable,zscale=p=bt709:t=bt709:m=bt709:r=tv,sidedata=mode=delete:type=MASTERING_DISPLAY_METADATA,sidedata=mode=delete:type=CONTENT_LIGHT_LEVEL',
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
        const SizedBox(height: 14),
        const Divider(),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          icon: const Icon(Icons.tune_rounded),
          label: Text(ar ? 'أخرى — جميع فلاتر FFmpeg (فيديو وصوت)...' : 'Other — All FFmpeg Filters...'),
          onPressed: () async {
            final fallbackF = <MapEntry<String, String>>[
              const MapEntry('vidstabdetect', 'Video stabilization pass 1'),
              const MapEntry('vidstabtransform', 'Video stabilization pass 2'),
              const MapEntry('rubberband', 'Audio tempo & pitch scaling'),
              const MapEntry('aresample=resampler=soxr', 'High-precision SoX audio resampler'),
              const MapEntry('unsharp=5:5:1.0:5:5:0.0', 'Sharpen or blur video'),
              const MapEntry('nlmeans', 'Non-local means video denoiser'),
              const MapEntry('eq=contrast=1.05:brightness=0.02:saturation=1.1', 'Adjust contrast, brightness, saturation'),
            ];
            await _showFullLibraryPickerDialog(
              title: ar ? 'جميع فلاتر FFmpeg' : 'All FFmpeg Filters',
              items: allFfmpegFilters.isNotEmpty ? allFfmpegFilters : fallbackF,
              currentValue: '',
              onSelected: (picked) {
                setState(() {
                  vfChain = vfChain.trim().isEmpty ? picked : '${vfChain.trim()},$picked';
                  vfCtrl.text = vfChain;
                });
                _refreshCommand();
              },
            );
          },
        ),
      ],
    );
  }

  Future<void> _prepareImageCommand() async {
    final targets = convertImgPaths.isNotEmpty ? convertImgPaths : (inputPath.isNotEmpty ? [inputPath] : <String>[]);
    if (targets.isEmpty) return;
    final dir = await _resolveOutputDir();
    if (!await dir.exists()) await dir.create(recursive: true);
    final firstSrc = targets.first;
    final base = firstSrc.split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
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
      cmdCtrl.text = 'ffmpeg -y -i "$firstSrc" $vArgs "$out"';
      statusText = targets.length > 1
          ? (ar ? 'جاهز (${targets.length} صورة)' : 'Ready (${targets.length} images)')
          : (ar ? 'جاهز — اضغط بدء التحويل' : 'Ready — press Start');
    });
  }

  Future<void> _probeExtractVideoFrames(String vp) async {
    final binPath = await _findEmbeddedFfmpegBin();
    if (binPath == null) return;
    final r = await Process.run(binPath, ['-hide_banner', '-i', vp], environment: {'LD_LIBRARY_PATH': File(binPath).parent.path});
    final pOut = '${r.stdout}\n${r.stderr}';
    double dur = 0.0;
    final dm = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)').firstMatch(pOut);
    if (dm != null) dur = (int.parse(dm.group(1)!) * 3600) + (int.parse(dm.group(2)!) * 60) + (double.tryParse(dm.group(3)!) ?? 0.0);
    double vidFps = 23.976;
    final fm = RegExp(r'([\d.]+)\s*fps').firstMatch(pOut);
    if (fm != null) vidFps = double.tryParse(fm.group(1)!) ?? 23.976;
    final targetFps = extractFpsMode == 'all' ? vidFps : (double.tryParse(extractFpsMode) ?? 1.0);
    if (mounted) {
      setState(() { mediaDurationSec = dur; extractTotalFrames = dur > 0 ? (dur * targetFps).round() : 0; });
    }
  }

  Future<void> _prepareExtractFramesCommand() async {
    if (extractVideoPath.isEmpty) return;
    await _probeExtractVideoFrames(extractVideoPath);
    Directory baseDir = await _resolveOutputDir();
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
    Directory baseDir = await _resolveOutputDir();
    if (!await baseDir.exists()) await baseDir.create(recursive: true);
    final sorted = List<String>.from(mergeImgPaths)..sort();
    final durPerFrame = (1.0 / fpsVal).toStringAsFixed(6);
    final isVp9 = mergeCodec == 'libvpx-vp9';
    final outExt = isVp9 ? 'webm' : 'mp4';
    final outVid = '${baseDir.path}/merged_images_${DateTime.now().millisecondsSinceEpoch}.$outExt';
    final bool supports10Bit = mergeCodec == 'hevc_mediacodec' || mergeCodec == 'libx265' || mergeCodec == 'libx264' || mergeCodec == 'libsvtav1' || isVp9;
    final bool is10Bit = mergeBitDepth == '10' && supports10Bit;
    final String filterPixFmt = is10Bit ? 'yuv420p10le' : 'yuv420p';
    final String vEnc;
    if (mergeCodec.contains('mediacodec')) {
      vEnc = is10Bit ? '-c:v $mergeCodec -b:v 10000k -pix_fmt p010le' : '-c:v $mergeCodec -b:v 8000k -pix_fmt nv12';
    } else if (mergeCodec == 'libx265') {
      vEnc = '-c:v libx265 -crf 22 -preset veryfast -pix_fmt $filterPixFmt';
    } else if (mergeCodec == 'libsvtav1') {
      vEnc = '-c:v libsvtav1 -crf 26 -preset 6 -pix_fmt $filterPixFmt';
    } else if (isVp9) {
      vEnc = '-c:v libvpx-vp9 -crf 28 -b:v 0 -cpu-used 4 -row-mt 1 -pix_fmt $filterPixFmt';
    } else {
      vEnc = '-c:v libx264 -crf 20 -preset veryfast -pix_fmt $filterPixFmt';
    }
    final outFpsStr = fpsVal < 1.0 ? '24' : (mergeFps.trim().isEmpty ? '24' : mergeFps.trim());
    bool isPortrait = false;
    try {
      final firstBytes = await File(sorted.first).readAsBytes();
      final completer = Completer<ui.Image>();
      ui.decodeImageFromList(firstBytes, (img) => completer.complete(img));
      final decodedImg = await completer.future;
      isPortrait = decodedImg.height > decodedImg.width;
      decodedImg.dispose();
    } catch (_) {}
    final int targetW = isPortrait ? 1080 : 1920;
    final int targetH = isPortrait ? 1920 : 1080;
    final inputsSb = StringBuffer();
    final filterSb = StringBuffer();
    final concatInputsSb = StringBuffer();
    for (int i = 0; i < sorted.length; i++) {
      final escapedImg = sorted[i].replaceAll('"', '\"');
      inputsSb.write(' -loop 1 -t $durPerFrame -i "$escapedImg"');
      filterSb.write('[$i:v]scale=$targetW:$targetH:force_original_aspect_ratio=decrease:out_color_matrix=bt709:out_range=tv,pad=$targetW:$targetH:(ow-iw)/2:(oh-ih)/2:black,setsar=1,format=$filterPixFmt,fps=$outFpsStr[v$i];');
      concatInputsSb.write('[v$i]');
    }
    filterSb.write('${concatInputsSb.toString()}concat=n=${sorted.length}:v=1:a=0[outv]');
    final int audioIdx = sorted.length;
    final audioIn = mergeAudioPath.isNotEmpty ? ' -i "$mergeAudioPath"' : '';
    final audioMap = mergeAudioPath.isNotEmpty ? ' -map $audioIdx:a:0' : '';
    final audioOut = mergeAudioPath.isNotEmpty ? (isVp9 ? ' -c:a libopus -b:a 160k -shortest' : ' -c:a aac -b:a 192k -shortest') : '';
    final String bt709Tags = isVp9 ? '' : ' -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv';
    setState(() {
      mediaDurationSec = sorted.length / fpsVal;
      mediaSourceFps = fpsVal;
      cmdCtrl.text = 'ffmpeg -y${inputsSb.toString()}$audioIn -filter_complex "${filterSb.toString()}" -map "[outv]"$audioMap $vEnc$bt709Tags$audioOut "$outVid"';
      statusText = '';
    });
  }

  Future<void> _pickMergeImageFolder() async {
    Future<void> openSystemSafFallback() async {
      final dirPath = await FilePicker.platform.getDirectoryPath();
      if (dirPath != null) {
        List<String> imgs = [];
        if (Platform.isAndroid && dirPath.startsWith('content://')) {
          try {
            const ch = MethodChannel('ffmpeg_studio/native');
            final list = await ch.invokeListMethod<String>('listSafDir', {'uri': dirPath});
            if (list != null) {
              imgs = list.where((p) => RegExp(r'\.(jpg|jpeg|png|webp|avif|bmp)$', caseSensitive: false).hasMatch(p)).toList()..sort();
            }
          } catch (_) {}
        } else {
          final dir = Directory(dirPath);
          if (await dir.exists()) {
            imgs = dir.listSync().whereType<File>().map((f) => f.path).where((p) => RegExp(r'\.(jpg|jpeg|png|webp|avif|bmp)$', caseSensitive: false).hasMatch(p)).toList()..sort();
          }
        }
        if (imgs.isNotEmpty) {
          setState(() => mergeImgPaths = imgs);
          await _prepareMergeImagesCommand();
        }
      }
    }

    if (!Platform.isAndroid) {
      await openSystemSafFallback();
      return;
    }

    var pPhotos = await Permission.photos.status;
    var pStorage = await Permission.storage.status;
    if (!pPhotos.isGranted && !pPhotos.isLimited && !pStorage.isGranted) {
      final req = await [Permission.photos, Permission.storage].request();
      pPhotos = req[Permission.photos] ?? pPhotos;
      pStorage = req[Permission.storage] ?? pStorage;
    }
    if (!pPhotos.isGranted && !pPhotos.isLimited && !pStorage.isGranted) {
      if (!mounted) return;
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.photo_library_outlined, size: 34, color: Colors.teal),
          title: Text(ar ? 'الوصول إلى ألبومات الصور' : 'Photo Library Access'),
          content: Text(
            ar
                ? 'لعرض مجلدات الصور والإطارات تلقائياً واختيارها بلمسة واحدة، يحتاج التطبيق إلى إذن الوصول للصور.\n\nيمكنك تفعيل الإذن من الإعدادات، أو المتابعة مباشرةً باستخدام منتقي النظام اليدوي.'
                : 'To automatically display and select your image and frame folders with one tap, the app needs Photos access.\n\nYou can enable it in Settings, or continue directly using the manual system picker.',
            style: const TextStyle(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'saf'),
              child: Text(ar ? 'استخدام منتقي النظام' : 'Use System Picker'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, 'settings'),
              icon: const Icon(Icons.settings, size: 18),
              label: Text(ar ? 'فتح الإعدادات' : 'Open Settings'),
            ),
          ],
        ),
      );
      if (choice == 'settings') {
        await openAppSettings();
      } else if (choice == 'saf') {
        await openSystemSafFallback();
      }
      return;
    }

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(child: Card(child: Padding(padding: const EdgeInsets.all(20), child: Row(mainAxisSize: MainAxisSize.min, children: [const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)), const SizedBox(width: 14), Text(ar ? 'جاري فحص مجلدات الصور...' : 'Scanning image folders...')])))),
      );
    }
    const ch = MethodChannel('ffmpeg_studio/native');
    final folders = <Map<String, dynamic>>[];
    try {
    final rawFolders = await ch.invokeListMethod<Map>('scanImageFolders') ?? [];
    final seenKeys = <String>{};

    for (final rf in rawFolders) {
      final key = (rf['key'] ?? '').toString();
      final name = (rf['name'] ?? 'Images').toString();
      final paths = ((rf['paths'] as List?) ?? []).map((e) => e.toString()).where((p) => p.isNotEmpty).toList()..sort();
      final uris = ((rf['uris'] as List?) ?? []).map((e) => e.toString()).where((p) => p.isNotEmpty).toList();
      if (paths.isNotEmpty || uris.isNotEmpty) {
        seenKeys.add(key);
        final low = '${name.toLowerCase()} ${key.toLowerCase()}';
        folders.add({'key': key, 'name': name, 'paths': paths, 'uris': uris, 'isFrame': low.contains('frame') || low.contains('فريم') || low.contains('إطار')});
      }
    }

    for (final base in ['/storage/emulated/0/Download', '/storage/emulated/0/Pictures', '/storage/emulated/0/DCIM']) {
      final bd = Directory(base);
      if (await bd.exists()) {
        try {
          final subs = await bd.list(followLinks: false).where((e) => e is Directory).cast<Directory>().toList();
          for (final sub in subs) {
            if (seenKeys.contains(sub.path)) continue;
            final entries = await sub.list(followLinks: false).toList();
            final imgs = entries.whereType<File>().map((f) => f.path).where((p) => RegExp(r'\.(jpg|jpeg|png|webp|avif|bmp)$', caseSensitive: false).hasMatch(p)).toList()..sort();
            if (imgs.isNotEmpty) {
              seenKeys.add(sub.path);
              final name = sub.path.split('/').last;
              final low = name.toLowerCase();
              folders.add({'key': sub.path, 'name': name, 'paths': imgs, 'uris': <String>[], 'isFrame': low.contains('frame') || low.contains('فريم') || low.contains('إطار')});
            }
          }
        } catch (_) {}
      }
    }

    folders.sort((a, b) {
      final fa = a['isFrame'] == true ? 0 : 1;
      final fb = b['isFrame'] == true ? 0 : 1;
      if (fa != fb) return fa.compareTo(fb);
      return (a['name'] as String).toLowerCase().compareTo((b['name'] as String).toLowerCase());
    });

    } finally {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
    if (!mounted) return;
    if (folders.isEmpty) {
      await openSystemSafFallback();
      return;
    }

    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Expanded(child: Text(ar ? 'اختر مجلد الصور' : 'Select Image Folder', style: const TextStyle(fontSize: 16))),
            TextButton.icon(
              onPressed: () => Navigator.pop(ctx, {'_saf': true}),
              icon: const Icon(Icons.folder_open, size: 16),
              label: Text(ar ? 'منتقي النظام' : 'System', style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 380,
          child: ListView.separated(
            itemCount: folders.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, idx) {
              final item = folders[idx];
              final isFrame = item['isFrame'] == true;
              final paths = item['paths'] as List<String>;
              final uris = item['uris'] as List<String>;
              final count = paths.isNotEmpty ? paths.length : uris.length;
              final thumbFile = paths.isNotEmpty ? File(paths.first) : null;
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 46,
                    height: 46,
                    child: thumbFile != null
                        ? Image.file(thumbFile, fit: BoxFit.cover, cacheWidth: 120)
                        : Container(
                            color: (isFrame ? Colors.amber : Colors.teal).withValues(alpha: 0.16),
                            child: Icon(isFrame ? Icons.movie_filter : Icons.folder, color: isFrame ? Colors.amber.shade800 : Colors.teal),
                          ),
                  ),
                ),
                title: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(item['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: isFrame ? FontWeight.bold : FontWeight.w500)),
                ),
                subtitle: Text(
                  ar ? '$count صورة${isFrame ? " • مجلد إطارات" : ""}' : '$count images${isFrame ? " • Frames" : ""}',
                  style: TextStyle(fontSize: 12, color: isFrame ? Colors.amber.shade800 : null),
                ),
                trailing: const Icon(Icons.touch_app, size: 18),
                onTap: () => Navigator.pop(ctx, item),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'إلغاء' : 'Cancel')),
        ],
      ),
    );

    if (picked == null) return;
    if (picked['_saf'] == true) {
      await openSystemSafFallback();
      return;
    }

    final rawPaths = picked['paths'] as List<String>;
    final rawUris = picked['uris'] as List<String>;
    final totalCnt = rawPaths.isNotEmpty ? rawPaths.length : rawUris.length;
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
                  const SizedBox(width: 14),
                  Text(ar ? 'جاري تجهيز $totalCnt صورة...' : 'Loading $totalCnt images...'),
                ],
              ),
            ),
          ),
        ),
      );
    }
    await Future.delayed(const Duration(milliseconds: 30));
    try {
      List<String> finalImgs = List<String>.from(rawPaths)..sort();
      if (finalImgs.isEmpty && rawUris.isNotEmpty) {
        final mat = await ch.invokeListMethod<String>('materializeMediaUris', {'items': rawUris}) ?? [];
        finalImgs = mat..sort();
      }
      if (finalImgs.isNotEmpty && mounted) {
        setState(() => mergeImgPaths = finalImgs);
        await _prepareMergeImagesCommand();
      }
    } finally {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  Widget _buildImagesTab() {
    final cleanImgName = convertImgPaths.isEmpty ? '' : convertImgPaths.first.split('/').last;
    final cleanVidName = extractVideoPath.isEmpty ? '' : extractVideoPath.split('/').last;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(ar ? 'تحويل صورة' : 'Convert', style: const TextStyle(fontSize: 12))),
            ButtonSegment(value: 1, label: Text(ar ? 'استخراج إطارات' : 'Extract Frames', style: const TextStyle(fontSize: 12))),
            ButtonSegment(value: 2, label: Text(ar ? 'دمج صور لفيديو' : 'Images -> Video', style: const TextStyle(fontSize: 12))),
          ],
          selected: {imgToolMode},
          onSelectionChanged: (s) => setState(() => imgToolMode = s.first),
        ),
        const SizedBox(height: 16),
        if (imgToolMode == 0) ...[
          FilledButton.icon(
            onPressed: () async {
              final res = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: true);
              if (res != null) {
                final paths = res.paths.whereType<String>().where((p) => p.isNotEmpty).toList();
                if (paths.isNotEmpty) {
                  setState(() { convertImgPaths = paths; inputPath = paths.first; });
                  await _prepareImageCommand();
                }
              }
            },
            icon: const Icon(Icons.image_search),
            label: Text(ar ? 'اختر صورة (أو عدة صور)' : 'Select Image(s)'),
          ),
          if (cleanImgName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Directionality(textDirection: TextDirection.ltr, child: Text(convertImgPaths.length > 1 ? '$cleanImgName (+${convertImgPaths.length - 1})' : cleanImgName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis))),
          ],
          const SizedBox(height: 16),
          _StyledDropdown<String>(
            value: imgFormat,
            labelText: ar ? 'صيغة الصورة' : 'Image Format',
            items: [
              const DropdownMenuItem(value: 'webp', child: Text('WebP')),
              DropdownMenuItem(value: 'avif', child: Text(ar ? 'AVIF (ضغط حديث فائق)' : 'AVIF (Modern Ultra Compression)')),
              const DropdownMenuItem(value: 'jpg', child: Text('JPEG (JPG)')),
              DropdownMenuItem(value: 'png', child: Text(ar ? 'PNG (بدون فقدان جودة)' : 'PNG (Lossless)')),
            ],
            onChanged: (v) async { if (v != null) { setState(() => imgFormat = v); await _prepareImageCommand(); } },
          ),
          if (imgFormat != 'png') ...[
            const SizedBox(height: 16),
            Text(ar ? 'جودة الصورة: ${imgQuality.toInt()}%' : 'Image Quality: ${imgQuality.toInt()}%', style: const TextStyle(fontWeight: FontWeight.w600)),
            Slider(value: imgQuality, min: 10, max: 100, divisions: 18, label: '${imgQuality.toInt()}%', onChanged: (v) async { setState(() => imgQuality = v); await _prepareImageCommand(); }),
          ],
          if (convertImgPaths.isNotEmpty) ...[
            const SizedBox(height: 12),
            Builder(builder: (context) {
              final imgs = convertImgPaths;
              final showCount = imgs.length > 4 ? 4 : imgs.length;
              final extraCount = imgs.length - 4;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: showCount == 1 ? 1 : 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1),
                    itemCount: showCount,
                    itemBuilder: (_, idx) {
                      final isMore = idx == 3 && extraCount > 0;
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(color: Colors.black12, child: Image.file(File(imgs[idx]), fit: BoxFit.cover, cacheWidth: 320)),
                            if (isMore) Container(color: Colors.black.withValues(alpha: 0.62), child: Center(child: Text('+$extraCount', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)))),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            }),
          ],
        ] else if (imgToolMode == 1) ...[
          FilledButton.icon(
            onPressed: () async {
              String? vp;
              if (Platform.isAndroid) {
                try { const ch = MethodChannel('ffmpeg_studio/native'); vp = await ch.invokeMethod<String>('pickFileDirect'); } catch (_) {}
              } else {
                final res = await FilePicker.platform.pickFiles(type: FileType.video);
                vp = res?.files.single.path;
              }
              if (vp != null && vp.isNotEmpty) { setState(() => extractVideoPath = vp!); await _prepareExtractFramesCommand(); }
            },
            icon: const Icon(Icons.video_library),
            label: Text(ar ? 'اختر فيديو لاستخراج صوره' : 'Select Video to Extract Frames'),
          ),
          if (cleanVidName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Directionality(textDirection: TextDirection.ltr, child: Text(cleanVidName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis))),
            if (extractTotalFrames > 0) ...[
              const SizedBox(height: 4),
              Center(child: Text(ar ? 'إجمالي الإطارات: $extractTotalFrames إطار' : 'Total Frames: $extractTotalFrames frames', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
            ],
          ],
          const SizedBox(height: 14),
          _StyledDropdown<String>(
            value: extractFpsMode,
            labelText: ar ? 'معدل استخراج الإطارات' : 'Frame Extraction Rate',
            items: [
              DropdownMenuItem(value: 'all', child: Text(ar ? 'كل الإطارات' : 'All Frames')),
              DropdownMenuItem(value: '1', child: Text(ar ? 'إطار واحد كل ثانية (1 fps)' : '1 frame/sec (1 fps)')),
              DropdownMenuItem(value: '5', child: Text(ar ? '5 إطارات في الثانية (5 fps)' : '5 frames/sec (5 fps)')),
              DropdownMenuItem(value: '10', child: Text(ar ? '10 إطارات في الثانية (10 fps)' : '10 frames/sec (10 fps)')),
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
              DropdownMenuItem(value: 'png', child: Text(ar ? 'PNG سريع (بدون فقدان جودة)' : 'PNG Fast Lossless')),
            ],
            onChanged: (v) async { if (v != null) { setState(() => extractImgFmt = v); await _prepareExtractFramesCommand(); } },
          ),
        ] else ...[
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _pickMergeImageFolder,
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
              DropdownMenuItem(value: '0.2', child: Text(ar ? '🖼️ ألبوم صور: 5 ثوانٍ لكل صورة (0.2 fps)' : '🖼️ Slideshow: 5s per image (0.2 fps)')),
              DropdownMenuItem(value: '0.33', child: Text(ar ? '🖼️ ألبوم صور: 3 ثوانٍ لكل صورة (0.33 fps)' : '🖼️ Slideshow: 3s per image (0.33 fps)')),
              DropdownMenuItem(value: '0.5', child: Text(ar ? '🖼️ ألبوم صور: ثانيتان لكل صورة (0.5 fps)' : '🖼️ Slideshow: 2s per image (0.5 fps)')),
              DropdownMenuItem(value: '1', child: Text(ar ? '🖼️ عرض صور: ثانية لكل صورة (1 fps)' : '🖼️ Slideshow: 1s per image (1 fps)')),
              DropdownMenuItem(value: '23.976', child: Text(ar ? '23.976 fps (سينما / أنمي أصلي)' : '23.976 fps (Cinema / Anime)')),
              DropdownMenuItem(value: '24', child: Text(ar ? '24 fps (سينما)' : '24 fps (Cinema)')),
              const DropdownMenuItem(value: '25', child: Text('25 fps (PAL)')),
              const DropdownMenuItem(value: '29.97', child: Text('29.97 fps (NTSC)')),
              DropdownMenuItem(value: '30', child: Text(ar ? '30 fps (قياسي)' : '30 fps (Standard)')),
              DropdownMenuItem(value: '60', child: Text(ar ? '60 fps (سلس)' : '60 fps (Smooth)')),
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
              decoration: InputDecoration(labelText: ar ? 'أدخل عدد الإطارات في الثانية (مثال: 23.976 أو 15)' : 'Custom FPS (e.g. 23.976 or 15)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) async { mergeFps = v; await _prepareMergeImagesCommand(); },
            ),
          ],
          const SizedBox(height: 12),
          _StyledDropdown<String>(
            value: mergeCodec,
            labelText: ar ? 'ترميز الفيديو الناتج' : 'Output Video Codec',
            items: [
              if (availableVideoCodecs.any((c) => c.contains('hevc_mediacodec')) || mergeCodec == 'hevc_mediacodec')
                DropdownMenuItem(value: 'hevc_mediacodec', child: Text(ar ? 'hevc_mediacodec (كرت الشاشة - سريع جداً)' : 'hevc_mediacodec (GPU Very Fast)')),
              if (availableVideoCodecs.any((c) => c.contains('h264_mediacodec')) || mergeCodec == 'h264_mediacodec')
                DropdownMenuItem(value: 'h264_mediacodec', child: Text(ar ? 'h264_mediacodec (كرت الشاشة - سريع جداً ومتوافق)' : 'h264_mediacodec (GPU Very Fast & Compatible)')),
              if (availableVideoCodecs.any((c) => c.contains('av1_mediacodec')) || mergeCodec == 'av1_mediacodec')
                DropdownMenuItem(value: 'av1_mediacodec', child: Text(ar ? 'av1_mediacodec (كرت الشاشة - متوسط السرعة)' : 'av1_mediacodec (GPU Medium Speed)')),
              DropdownMenuItem(value: 'libx264', child: Text(ar ? 'libx264 (المعالج - سريع)' : 'libx264 (CPU Fast)')),
              DropdownMenuItem(value: 'libx265', child: Text(ar ? 'libx265 (المعالج - متوسط السرعة / ضغط عالي)' : 'libx265 (CPU Medium / High Compression)')),
              DropdownMenuItem(value: 'libsvtav1', child: Text(ar ? 'libsvtav1 (المعالج - بطيء / ضغط فائق)' : 'libsvtav1 (CPU Slow / Ultra Compression)')),
              DropdownMenuItem(value: 'libvpx-vp9', child: Text(ar ? 'libvpx-vp9 (المعالج - بطيء جداً / WebM)' : 'libvpx-vp9 (CPU Very Slow / WebM)')),
            ],
            onChanged: (v) async {
              if (v == null || v == mergeCodec) return;
              final ok10 = v == 'hevc_mediacodec' || v == 'libx265' || v == 'libx264' || v == 'libsvtav1' || v == 'libvpx-vp9';
              if (!ok10 && mergeBitDepth == '10') {
                final primaryClr = Theme.of(context).colorScheme.primary;
                final confirm8 = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: primaryClr.withValues(alpha: 0.55), width: 1.5),
                    ),
                    icon: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primaryClr.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.info_outline_rounded, color: primaryClr, size: 34),
                    ),
                    title: Text(
                      ar ? 'تنبيه توافق عمق اللون' : 'Bit Depth Compatibility Notice',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    content: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: primaryClr.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        ar
                            ? 'الترميز المختار (‎$v‎) لا يدعم عمق اللون ‎10-bit‎.\nهل تريد التحويل إلى ‎8-bit‎ للمتابعة؟'
                            : 'The selected codec ($v) does not support 10-bit color depth.\nSwitch to 8-bit to continue?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13.5, height: 1.5),
                      ),
                    ),
                    actionsAlignment: MainAxisAlignment.center,
                    actions: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(ar ? 'إلغاء' : 'Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(ar ? 'حسناً (8-bit)' : 'OK (8-bit)'),
                      ),
                    ],
                  ),
                );
                if (confirm8 != true) return;
                setState(() {
                  mergeCodec = v;
                  mergeBitDepth = '8';
                });
              } else {
                setState(() => mergeCodec = v);
              }
              await _prepareMergeImagesCommand();
            },
          ),
          const SizedBox(height: 12),
          _StyledDropdown<String>(
            value: mergeBitDepth,
            labelText: ar ? 'عمق اللون (Bit Depth)' : 'Color Bit Depth',
            items: [
              DropdownMenuItem(value: '8', child: Text(ar ? '8-bit (قياسي ومتوافق)' : '8-bit (Standard & Compatible)')),
              DropdownMenuItem(value: '10', child: Text(ar ? '10-bit (تدرج لوني أعمق)' : '10-bit (Deeper Color Gradient)')),
            ],
            onChanged: (v) async {
              if (v == null || v == mergeBitDepth) return;
              final ok10 = mergeCodec == 'hevc_mediacodec' || mergeCodec == 'libx265' || mergeCodec == 'libx264' || mergeCodec == 'libsvtav1' || mergeCodec == 'libvpx-vp9';
              if (v == '10' && !ok10) {
                final primaryClr = Theme.of(context).colorScheme.primary;
                final switchHevc = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: primaryClr.withValues(alpha: 0.55), width: 1.5),
                    ),
                    icon: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primaryClr.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.info_outline_rounded, color: primaryClr, size: 34),
                    ),
                    title: Text(
                      ar ? 'تنبيه توافق عمق اللون' : 'Bit Depth Compatibility Notice',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    content: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: primaryClr.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        ar
                            ? 'الترميز الحالي (‎$mergeCodec‎) لا يدعم عمق اللون ‎10-bit‎.\nالترميزات الداعمة لـ ‎10-bit‎ هي: hevc_mediacodec / libx265 / libx264 / libsvtav1 / libvpx-vp9.\n\nهل تريد التحويل إلى ‎hevc_mediacodec‎ لتفعيل ‎10-bit‎، أم الإبقاء على ‎8-bit‎؟'
                            : 'Current codec ($mergeCodec) does not support 10-bit.\nSupported 10-bit codecs: hevc_mediacodec / libx265 / libx264 / libsvtav1 / libvpx-vp9.\n\nSwitch to hevc_mediacodec for 10-bit, or keep 8-bit?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, height: 1.5),
                      ),
                    ),
                    actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    actions: [
                      SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                              ),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(
                                ar ? 'حسناً (HEVC ‎10-bit‎)' : 'OK (HEVC 10-bit)',
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                              ),
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(
                                ar ? 'إبقاء ‎8-bit‎' : 'Keep 8-bit',
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
                if (switchHevc == true) {
                  setState(() {
                    mergeCodec = 'hevc_mediacodec';
                    mergeBitDepth = '10';
                  });
                  await _prepareMergeImagesCommand();
                } else if (switchHevc == false) {
                  setState(() {
                    mergeBitDepth = '8';
                  });
                  await _prepareMergeImagesCommand();
                }
                return;
              }
              setState(() => mergeBitDepth = v);
              await _prepareMergeImagesCommand();
            },
          ),
          if (mergeCodec == 'libx264' && mergeBitDepth == '10') ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ar
                          ? 'تنبيه: بعض الهواتف ومشغلات النظام لا تدعم تشغيل فيديو ‎10-bit‎ بهذا الترميز؛ استخدم مشغل VLC أو MPV أو MX Player لتشغيله.'
                          : 'Notice: Some phones and stock players do not support 10-bit playback with this codec; use VLC, MPV, or MX Player to play it.',
                      style: const TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  String? ap;
                  if (Platform.isAndroid) {
                    try { const ch = MethodChannel('ffmpeg_studio/native'); ap = await ch.invokeMethod<String>('pickFileDirect'); } catch (_) {}
                  } else {
                    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
                    ap = res?.files.single.path;
                  }
                  if (ap != null && ap.isNotEmpty) {
                    setState(() => mergeAudioPath = ap!);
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
          if (mergeImgPaths.isNotEmpty) ...[
            const SizedBox(height: 16),
            Builder(builder: (context) {
              final sorted = List<String>.from(mergeImgPaths)..sort();
              final previewFrames = sorted.take(3).toList();
              final folderName = sorted.first.split('/').length > 1 ? sorted.first.split('/')[sorted.first.split('/').length - 2] : 'Frames';
              final fpsVal = double.tryParse(mergeFps.trim()) ?? 24.0;
              final estSec = fpsVal > 0 ? (sorted.length / fpsVal).toStringAsFixed(1) : '0.0';
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 270),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 96,
                        height: 18,
                        margin: const EdgeInsets.only(left: 12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          borderRadius: const BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10)),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.amber.shade700, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 82,
                              child: Row(
                                children: List.generate(previewFrames.length, (i) {
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(right: i == previewFrames.length - 1 ? 0 : 6),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.file(File(previewFrames[i]), fit: BoxFit.cover, height: 82, cacheWidth: 240),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.folder_special, color: Colors.amber.shade800, size: 18),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(folderName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ),
                                ),
                                Text(
                                  ar ? '${sorted.length} إطار • ${estSec}ث' : '${sorted.length} frames • ${estSec}s',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.amber.shade900),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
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
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark ? 0.50 : 0.35,
                    ),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 20, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        warnings.map((w) => w.replaceFirst(RegExp(r'^⚠️\s*'), '')).join('\n'),
                        style: const TextStyle(fontSize: 12.5, height: 1.45),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: Icon(Icons.close, size: 18, color: Theme.of(context).colorScheme.primary),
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
            ValueListenableBuilder<({double ratio, String text})>(
              valueListenable: _progressNotifier,
              builder: (context, pState, _) {
                final curRatio = pState.ratio;
                final curTxt = pState.text;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(value: curRatio),
                    const SizedBox(height: 8),
                    Row(children: [
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: isRunning
                            ? FilledButton(
                                onPressed: null,
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  minimumSize: const Size(42, 36),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Icon(Icons.play_arrow, size: 18),
                              )
                            : FilledButton.icon(
                                onPressed: _startEncoding,
                                icon: const Icon(Icons.play_arrow, size: 19),
                                label: Text(ar ? 'بدء التحويل' : 'Start'),
                              ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: isRunning
                            ? OutlinedButton.icon(
                                onPressed: _stopEncoding,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  minimumSize: const Size(0, 36),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.stop, size: 17),
                                label: Text(ar ? 'إيقاف' : 'Stop', style: const TextStyle(fontSize: 12.5)),
                              )
                            : OutlinedButton.icon(
                                onPressed: null,
                                icon: const Icon(Icons.stop, size: 19),
                                label: Text(ar ? 'إيقاف' : 'Stop'),
                              ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: ar ? Alignment.centerLeft : Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Directionality(
                              textDirection: (curTxt.contains('%') || curTxt.contains('/')) ? TextDirection.ltr : (ar ? TextDirection.rtl : TextDirection.ltr),
                              child: Text(curTxt, maxLines: 1, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, fontFeatures: [FontFeature.tabularFigures()])),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ],
                );
              },
            ),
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
