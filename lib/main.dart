import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_extended_flutter/ffprobe_kit.dart';
import 'package:ffmpeg_kit_extended_flutter/return_code.dart';
import 'rust_bridge.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueAccent,
        brightness: Brightness.light,
      ),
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
        onToggleTheme: () => setState(() =>
            themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
      ),
    );
  }
}

class StudioHomePage extends StatefulWidget {
  final bool isArabic;
  final VoidCallback onToggleLang;
  final VoidCallback onToggleTheme;
  const StudioHomePage({
    super.key,
    required this.isArabic,
    required this.onToggleLang,
    required this.onToggleTheme,
  });
  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends State<StudioHomePage> with WidgetsBindingObserver {
  String inputPath = '';
  String mediaDetails = '';
  String format = 'mkv';
  String videoCodec = 'hevc_mediacodec (GPU)';
  List<String> availableVideoCodecs = [
    'copy',
    'hevc_mediacodec (GPU)',
    'h264_mediacodec (GPU)',
    'av1_mediacodec (GPU)',
    'libx265',
    'libx264',
    'libvpx-vp9',
    'libsvtav1',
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
  String imgFormat = 'webp';
  double imgQuality = 85;
  int imgRotate = 0;
  final cmdCtrl = TextEditingController();
  List<String> warnings = [];
  bool isRunning = false;
  double progress = 0.0;
  double mediaDurationSec = 0.0;
  String statusText = '';

  bool get ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cleanTempCache();
    _detectAvailableEncoders();
    statusText = ar ? 'جاهز للعمل' : 'Ready';
  }

  Future<void> _detectAvailableEncoders() async {
    try {
      final session = await FFmpegKit.execute('-hide_banner -encoders');
      final out = await session.getAllLogsAsString() ?? '';
      final candidates = [
        'hevc_mediacodec',
        'h264_mediacodec',
        'av1_mediacodec',
        'libsvtav1',
        'libx265',
        'libx264',
        'libvpx-vp9',
        'libaom-av1',
      ];
      final found = <String>['copy'];
      for (final c in candidates) {
        if (out.contains(c)) {
          found.add(c.endsWith('_mediacodec') ? '$c (GPU)' : c);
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
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ar ? 'إغلاق' : 'Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _cleanTempCache() async {
    try {
      final tmp = await getTemporaryDirectory();
      if (await tmp.exists()) {
        await for (final entity in tmp.list()) {
          await entity.delete(recursive: true);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cmdCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _resetAllFields();
    }
  }

  void _resetAllFields() {
    if (!mounted) return;
    setState(() {
      inputPath = '';
      mediaDetails = '';
      format = 'mkv';
      videoCodec = 'hevc_mediacodec (GPU)';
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
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    final baseName = inputPath.isEmpty
        ? 'output'
        : inputPath.split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
    final ext = format;
    var candidate = '${dir.path}/$baseName(1).$ext';
    var idx = 2;
    while (await File(candidate).exists()) {
      candidate = '${dir.path}/$baseName($idx).$ext';
      idx++;
    }
    return candidate;
  }

  Future<void> _refreshCommand() async {
    if (inputPath.isEmpty) return;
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
      warnings = res.warnings;
    });
  }

  Future<void> _pickInputFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res != null && res.files.single.path != null) {
      final path = res.files.single.path!;
      setState(() {
        inputPath = path;
        mediaDetails = ar ? '⏳ جاري قراءة معلومات الملف...' : '⏳ Probing media info...';
      });
      final session = await FFprobeKit.getMediaInformation(path);
      final info = session.getMediaInformation();
      if (info != null) {
        final dur = double.tryParse(info.getDuration() ?? '0') ?? 0.0;
        final sz = ((int.tryParse(info.getSize() ?? '0') ?? 0) / 1048576.0).toStringAsFixed(1);
        final streams = info.getStreams();
        final lines = <String>[
          '${ar ? "الحجم" : "Size"}: $sz MB | ${ar ? "المدة" : "Duration"}: ${(dur ~/ 60).toString().padLeft(2, '0')}:${(dur.toInt() % 60).toString().padLeft(2, '0')}',
        ];
        for (final s in streams) {
          lines.add('• ${s.getType()?.toUpperCase()}: ${s.getCodec()} ${s.getWidth() ?? ""}x${s.getHeight() ?? ""}');
        }
        setState(() {
          mediaDurationSec = dur;
          mediaDetails = lines.join('\n');
        });
      }
      await _refreshCommand();
    }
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
      progress = 0.0;
      statusText = ar ? '⏳ جاري المعالجة...' : '⏳ Encoding...';
    });
    await FFmpegKit.executeAsync(
      cmd,
      (session) async {
        final rc = await session.getReturnCode();
        await _cleanTempCache();
        setState(() {
          isRunning = false;
          if (ReturnCode.isSuccess(rc)) {
            progress = 1.0;
            statusText = ar ? '✅ اكتمل التحويل بنجاح!' : '✅ Encoding completed!';
          } else if (ReturnCode.isCancel(rc)) {
            statusText = ar ? 'تم إيقاف التحويل.' : 'Encoding cancelled.';
          } else {
            statusText = ar ? '❌ حدث خطأ أثناء التحويل.' : '❌ Encoding failed.';
            session.getAllLogsAsString().then((logs) {
              final lines = (logs ?? '').split('\n').where((l) => l.trim().isNotEmpty).toList();
              final tail = lines.length > 8 ? lines.sublist(lines.length - 8).join('\n') : lines.join('\n');
              _showErrorDialog(tail);
            });
          }
        });
      },
      null,
      (stats) {
        if (mediaDurationSec > 0) {
          final r = ((stats.getTime() / 1000.0) / mediaDurationSec).clamp(0.0, 1.0);
          setState(() {
            progress = r;
            statusText = '${(r * 100).toStringAsFixed(1)}%';
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (isRunning) {
          await FFmpegKit.cancel();
        }
        await _cleanTempCache();
        _resetAllFields();
        SystemNavigator.pop();
      },
      child: DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FFmpeg Studio', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _resetAllFields, tooltip: ar ? 'إعادة ضبط' : 'Reset'), IconButton(icon: const Icon(Icons.brightness_6), onPressed: widget.onToggleTheme),
            TextButton(
              onPressed: widget.onToggleLang,
              child: Text(ar ? 'EN' : 'عربي', style: const TextStyle(fontWeight: FontWeight.bold)),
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
            _buildGeneralTab(),
            _buildVideoTab(),
            _buildAudioTab(),
            _buildSubtitlesTab(),
            _buildFiltersTab(),
            _buildImagesTab(),
          ],
        ),
        bottomNavigationBar: _buildBottomBar(),
      ),
      ),
    );
  }

  Widget _buildGeneralTab() {
    const formats = ['mkv', 'mp4', 'webm', 'mov', 'avi', 'mp3', 'm4a', 'flac', 'wav', 'opus', 'gif', 'webp'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: _pickInputFile,
          icon: const Icon(Icons.upload_file),
          label: Text(ar ? 'اختر ملف الفيديو أو الصوت' : 'Select Video or Audio File'),
        ),
        const SizedBox(height: 8),
        Text(inputPath.isEmpty ? (ar ? 'لم يتم اختيار ملف' : 'No file selected') : inputPath, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: format,
          decoration: InputDecoration(labelText: ar ? 'صيغة الإخراج (Format)' : 'Output Format'),
          items: formats.map((f) => DropdownMenuItem(value: f, child: Text(f.toUpperCase()))).toList(),
          onChanged: (v) { if (v != null) { setState(() => format = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(mediaDetails.isEmpty ? (ar ? 'معلومات الملف ستظهر هنا...' : 'Media details...') : mediaDetails))),
      ],
    );
  }

  List<String> _presetOptionsForCodec(String vc) {
    final low = vc.toLowerCase();
    if (low.contains("svtav1")) {
      return ["", "4", "6", "8", "10", "12", "13"];
    } else if (low.contains("vpx") || low.contains("aom")) {
      return ["", "1", "2", "4", "6", "7"];
    } else if (low == "copy" || low.startsWith("none") || low.contains("mediacodec")) {
      return [""];
    }
    return ["", "ultrafast", "superfast", "veryfast", "faster", "fast", "medium", "slow", "slower", "veryslow"];
  }

  Widget _buildVideoTab() {
    final codecs = availableVideoCodecs;
    final qItems = <MapEntry<String, String>>[
      MapEntry("", ar ? "افتراضي (Default)" : "Default"),
      MapEntry("16", ar ? "16 - جودة فائقة (Visually Lossless)" : "16 - Visually Lossless"),
      MapEntry("20", ar ? "20 - جودة عالية جداً (High Quality)" : "20 - High Quality"),
      MapEntry("22", ar ? "22 - موصى به (Recommended)" : "22 - Recommended"),
      MapEntry("24", ar ? "24 - متوازن (Balanced)" : "24 - Balanced"),
      MapEntry("28", ar ? "28 - مضغوط للويب (Compact)" : "28 - Compact"),
      MapEntry("32", ar ? "32 - حجم صغير (Small Size)" : "32 - Small Size"),
      MapEntry("custom", ar ? "✏️ مخصص (Custom)..." : "✏️ Custom..."),
    ];
    final brItems = <MapEntry<String, String>>[
      MapEntry("", ar ? "تلقائي (Auto)" : "Auto"),
      const MapEntry("2000k", "2 Mbps (2000k)"),
      const MapEntry("4000k", "4 Mbps (4000k)"),
      const MapEntry("6000k", "6 Mbps (6000k)"),
      const MapEntry("8000k", "8 Mbps (8000k - HD)"),
      const MapEntry("12000k", "12 Mbps (12000k - FullHD)"),
      const MapEntry("20000k", "20 Mbps (20000k - 4K)"),
      MapEntry("custom", ar ? "✏️ مخصص (Custom)..." : "✏️ Custom..."),
    ];
    final pOpts = _presetOptionsForCodec(videoCodec);
    final hasPresets = pOpts.length > 1;
    if (!pOpts.contains(preset)) preset = "";

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: videoCodec,
          decoration: InputDecoration(labelText: ar ? "ترميز الفيديو (-c:v)" : "Video Codec (-c:v)"),
          items: codecs.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() {
                videoCodec = v;
                preset = "";
              });
              _refreshCommand();
            }
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: crfPreset,
          decoration: InputDecoration(labelText: ar ? "معامل الجودة (CRF / CQ)" : "Quality Factor (CRF / CQ)"),
          items: qItems.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() {
                crfPreset = v;
                if (v == "custom") {
                  customCrf = true;
                } else {
                  customCrf = false;
                  crf = v;
                }
              });
              _refreshCommand();
            }
          },
        ),
        if (customCrf) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: crf,
            decoration: InputDecoration(labelText: ar ? "أدخل رقم الجودة المخصص (مثال: 19)" : "Custom Quality Value (e.g. 19)"),
            keyboardType: TextInputType.number,
            onChanged: (v) {
              crf = v;
              _refreshCommand();
            },
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: vBitratePreset,
          decoration: InputDecoration(labelText: ar ? "معدل البت (-b:v — مهم لكرت الشاشة)" : "Video Bitrate (-b:v — Key for GPU)"),
          items: brItems.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() {
                vBitratePreset = v;
                if (v == "custom") {
                  customVBitrate = true;
                } else {
                  customVBitrate = false;
                  vBitrate = v;
                }
              });
              _refreshCommand();
            }
          },
        ),
        if (customVBitrate) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: vBitrate,
            decoration: InputDecoration(labelText: ar ? "أدخل معدل البت المخصص (مثال: 10000k أو 10M)" : "Custom Bitrate (e.g. 10000k or 10M)"),
            onChanged: (v) {
              vBitrate = v;
              _refreshCommand();
            },
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: preset,
          decoration: InputDecoration(
            labelText: hasPresets
                ? (ar ? "سرعة الضغط (-preset)" : "Encoding Speed (-preset)")
                : (ar ? "السرعة (غير متاحة لهذا الترميز)" : "Speed (N/A for this codec)"),
          ),
          items: pOpts
              .map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(p.isEmpty ? (ar ? "افتراضي (Default)" : "Default") : p),
                  ))
              .toList(),
          onChanged: hasPresets
              ? (v) {
                  if (v != null) {
                    setState(() => preset = v);
                    _refreshCommand();
                  }
                }
              : null,
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: bitDepth,
            decoration: InputDecoration(labelText: ar ? "عمق الألوان" : "Color Depth"),
            items: const [DropdownMenuItem(value: "8", child: Text("8-bit")), DropdownMenuItem(value: "10", child: Text("10-bit (HDR/Pro)"))],
            onChanged: (v) { if (v != null) { setState(() => bitDepth = v); _refreshCommand(); } },
          )),
          const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<String>(
            value: chroma,
            decoration: InputDecoration(labelText: ar ? "تنسيق البكسل" : "Chroma"),
            items: const [DropdownMenuItem(value: "420", child: Text("4:2:0")), DropdownMenuItem(value: "422", child: Text("4:2:2")), DropdownMenuItem(value: "444", child: Text("4:4:4"))],
            onChanged: (v) { if (v != null) { setState(() => chroma = v); _refreshCommand(); } },
          )),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(decoration: InputDecoration(labelText: ar ? "بداية القص (-ss)" : "Trim Start", hintText: "00:00:10"), onChanged: (v) { trimStart = v; _refreshCommand(); })),
          const SizedBox(width: 12),
          Expanded(child: TextFormField(decoration: InputDecoration(labelText: ar ? "نهاية القص (-to)" : "Trim End", hintText: "00:01:00"), onChanged: (v) { trimEnd = v; _refreshCommand(); })),
        ]),
      ],
    );
  }

  Widget _buildAudioTab() {
    const aCodecs = ['copy', 'aac', 'libopus', 'eac3', 'ac3', 'flac', 'libmp3lame', 'pcm_s16le', 'none'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: audioCodec,
          decoration: InputDecoration(labelText: ar ? 'ترميز الصوت (-c:a)' : 'Audio Codec (-c:a)'),
          items: aCodecs.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) { if (v != null) { setState(() => audioCodec = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: audioChannels,
          decoration: InputDecoration(labelText: ar ? 'القنوات الصوتية (Surround)' : 'Audio Channels'),
          items: [
            DropdownMenuItem(value: '', child: Text(ar ? 'الأصلية (Original)' : 'Original')),
            const DropdownMenuItem(value: '1', child: Text('Mono (1.0)')),
            const DropdownMenuItem(value: '2', child: Text('Stereo (2.0)')),
            const DropdownMenuItem(value: '6', child: Text('5.1 Surround (6ch)')),
            const DropdownMenuItem(value: '6.1', child: Text('6.1 Surround (7ch)')),
            const DropdownMenuItem(value: '8', child: Text('7.1 Surround (8ch)')),
          ],
          onChanged: (v) { if (v != null) { setState(() => audioChannels = v); _refreshCommand(); } },
        ),
        const SizedBox(height: 12),
        TextFormField(initialValue: audioBitrate, decoration: InputDecoration(labelText: ar ? 'معدل البت (-b:a)' : 'Audio Bitrate'), onChanged: (v) { audioBitrate = v; _refreshCommand(); }),
        SwitchListTile(
          title: Text(ar ? 'تطبيع مستوى الصوت الذكي (EBU R128)' : 'Loudness Normalization'),
          value: loudnorm,
          onChanged: (v) { setState(() => loudnorm = v); _refreshCommand(); },
        ),
      ],
    );
  }

  Widget _buildSubtitlesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final res = await FilePicker.platform.pickFiles(type: FileType.any);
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

  Widget _buildImagesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: imgFormat,
          decoration: InputDecoration(labelText: ar ? 'صيغة الصورة' : 'Image Format'),
          items: const [
            DropdownMenuItem(value: 'webp', child: Text('WebP')),
            DropdownMenuItem(value: 'avif', child: Text('AVIF')),
            DropdownMenuItem(value: 'jpg', child: Text('JPEG')),
            DropdownMenuItem(value: 'png', child: Text('PNG')),
          ],
          onChanged: (v) { if (v != null) setState(() => imgFormat = v); },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            final res = await FilePicker.platform.pickFiles(type: FileType.image);
            if (res != null && res.files.single.path != null) {
              final inp = res.files.single.path!;
              final out = '${inp.replaceAll(RegExp(r'\.[^.]+$'), '')}_studio.$imgFormat';
              setState(() => cmdCtrl.text = 'ffmpeg -y -i "$inp" -q:v ${imgQuality.toInt()} "$out"');
              await _startEncoding();
            }
          },
          icon: const Icon(Icons.auto_fix_high),
          label: Text(ar ? 'اختر صورة وحوّلها فوراً' : 'Pick & Convert Image Now'),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.25)))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (warnings.isNotEmpty)
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(warnings.join('\n'), style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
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
              OutlinedButton.icon(onPressed: isRunning ? () => FFmpegKit.cancel() : null, icon: const Icon(Icons.stop), label: Text(ar ? 'إيقاف' : 'Stop')),
              const Spacer(),
              Flexible(child: Text(statusText, overflow: TextOverflow.ellipsis)),
            ]),
          ],
        ),
      ),
    );
  }
}
