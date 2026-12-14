<div align="center">
  <img src="store_assets/feature_graphic_1024x500.png" alt="FFmpeg Studio Mobile Banner" width="100%" />
  <br /><br />
  <img src="assets/icon.png" alt="FFmpeg Studio Mobile Icon" width="110" />
  <h1>FFmpeg Studio Mobile</h1>
  <p>
    <em>A fast, full-featured FFmpeg &amp; Hardware-Accelerated Media Studio for Android</em>
  </p>
  <p dir="rtl">
    <strong>استوديو متكامل وسريع لتحويل وضغط الفيديو والصوت والترجمة والصور على أندرويد</strong>
  </p>

  <p>
    <a href="https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest"><img src="https://img.shields.io/badge/Release-v1.0.3-orange?style=for-the-badge&logo=github" alt="Release v1.0.3" /></a>
    <a href="https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest/download/FFmpeg-Studio-Mobile-v1.0.3.apk"><img src="https://img.shields.io/badge/Download-Latest%20APK-2ea44f?style=for-the-badge&logo=android&logoColor=white" alt="Download APK" /></a>
    <a href="https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest/download/FFmpeg-Studio-Mobile-v1.0.3.apk"><img src="https://img.shields.io/badge/Android-ARM64-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android ARM64" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue?style=for-the-badge" alt="License GPLv3" /></a>
  </p>
</div>

---

## 🎬 Demo & Screenshots / معاينة ولقطات من التطبيق



https://github.com/user-attachments/assets/8e080648-a6e3-43f9-90e0-0c505d9db14a



<div align="center">
  <p align="center">
    <img src="store_assets/Screenshot_20261214_035254.jpg" alt="Screenshot 1" width="30%" />
    <img src="store_assets/Screenshot_20261214_035316.jpg" alt="Screenshot 3" width="30%" />
  </p>
</div>

---

<div dir="ltr" align="left">

## 🚀 Key Features

* ⚡ **Hardware-Accelerated Encoding & Decoding:**
  * Full support for Android **MediaCodec** and **Vulkan** hardware pipelines (`H.264`, `HEVC`, `AV1`, `VP9`), alongside software encoders (`libx264`, `libx265`, `libsvtav1`, `libvpx-vp9`, `ProRes`, `FFV1`).
* 🚀 **Zero-Copy Large File Handling (`20GB+`):**
  * Direct file path resolution without duplicating huge media files into temporary cache.
* 🛡️ **Smart Compatibility Checks & One-Tap Auto-Fix:**
  * Automatically disables unsupported bit-depths/chroma modes per codec, warns about container mismatches, and outputs standard `+faststart` MP4 files compatible with mobile players and **Samsung Smart View**.
* 💬 **Advanced Subtitle Engine:**
  * Supports both **Softsub** muxing and **Hardsub** burn-in (`libass`) with custom font folders and automatic Arabic RTL punctuation alignment.
* 🖼️ **Batch Image Converter & Frame Extractor / Merger:**
  * Convert images to `WebP`, `AVIF`, `JPG`, and `PNG` with a `2×2` preview grid, extract video frames with a smooth tabular progress counter, or merge frame folders into video with optional audio.
* 🎛️ **Full Audio Control:**
  * Adjust bitrate, channels (`Mono`, `Stereo`, `5.1`, `7.1`), sample rate (`Hz`), volume gain (`dB`), and loudness normalization (`Loudnorm`).

## 📥 Installation & Direct Download

1. **Direct APK Download:** Tap **[FFmpeg-Studio-Mobile-v1.0.3.apk](https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest/download/FFmpeg-Studio-Mobile-v1.0.3.apk)** to download immediately.
2. Or visit **[Latest Releases](https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest)** to view release notes and assets.

## 📄 License & Privacy

* Licensed under the **[GNU General Public License v3.0 (GPL-3.0)](LICENSE)** (compatible with bundled FFmpeg libraries).
* All media processing happens **100% locally on your device**; no files are uploaded to any server. See **[PRIVACY_POLICY.md](PRIVACY_POLICY.md)** for full details.

</div>

---

<div dir="rtl" align="right">

## 🌟 المزايا الرئيسية

* ⚡ **تسريع عتادي فائق (GPU / Hardware Acceleration):**
  * دعم ترميز وفك ترميز المعالج الرسومي عبر **MediaCodec** و **Vulkan** (`H.264`, `HEVC`, `AV1`, `VP9`) بالإضافة إلى ترميزات المعالج الاحترافية (`libx264`, `libx265`, `libsvtav1`, `libvpx-vp9`, `ProRes`, `FFV1`).
* 🚀 **معالجة فورية للملفات الضخمة (`20GB+`):**
  * قراءة مباشرة من وحدة التخزين دون نسخ الملفات إلى الكاش (`Zero-Copy`) لبدء الفحص والتحويل خلال ثوانٍ معدودة.
* 🛡️ **توافق ذكي مع إشعارات الإصلاح التلقائي (`Auto-Fix`):**
  * فحص تلقائي لتوافق الصيغ والترميزات وأعماق الألوان (`8-bit` / `10-bit` و `Chroma 4:2:0 / 4:2:2 / 4:4:4`) مع زر إصلاح بنقرة واحدة، وإخراج قياسي (`+faststart`) متوافق تماماً مع مشغلات الهواتف وتلفزيونات **Samsung Smart View**.
* 💬 **إدارة متكاملة للترجمة (`Subtitles`):**
  * دعم الدمج السريع بدون إعادة ترميز (`Softsub`) أو حرق الترجمة داخل الفيديو (`Hardsub`) مع اختيار مجلد الخطوط المخصصة وتنسيق علامات الترقيم العربية (`RTL`) تلقائياً أثناء الحرق.
* 🖼️ **استوديو الصور واستخراج ودمج الفريمات (`Images & Frames`):**
  * تحويل الصور الفردية والدفعيّة (`WebP`, `AVIF`, `JPG`, `PNG`) مع معاينة شبكية `2×2`.
  * استخراج جميع إطارات الفيديو بدقة عالية، أو دمج مجلد صور الفريمات إلى فيديو بلمسة واحدة مع خيار إضافة مسار صوتي.
* 🎛️ **تحكم كامل بالصوت (`Audio`):**
  * تعديل معدل البت، القنوات (`Mono`, `Stereo`, `5.1`, `7.1`)، تردد العينة (`Hz`)، رفع/خفض الصوت (`dB`)، وتطبيع مستوى الصوت (`Loudnorm`).

## 📥 التثبيت والتحميل المباشر

1. **تحميل مباشر فوري:** اضغط هنا لتحميل **[FFmpeg-Studio-Mobile-v1.0.3.apk](https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest/download/FFmpeg-Studio-Mobile-v1.0.3.apk)** مباشرةً على هاتفك.
2. أو انتقل إلى صفحة **[أحدث الإصدارات (Latest Releases)](https://github.com/Alsawagh8/ffmpeg-studio-mobile/releases/latest)** لعرض سجل التغييرات وجميع الملفات.

## 📄 الرخصة والخصوصية

* مرخّص بموجب رخصة **[GNU General Public License v3.0 (GPL-3.0)](LICENSE)** المتوافقة مع مكتبات FFmpeg المدمجة.
* جميع عمليات التحويل والمعالجة تتم **محلياً بالكامل على جهازك** دون رفع أي ملفات إلى أي خادم خارجي. راجع **[سياسة الخصوصية (PRIVACY_POLICY.md)](PRIVACY_POLICY.md)** لمزيد من التفاصيل.

</div>
