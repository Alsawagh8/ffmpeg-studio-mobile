use serde::{Deserialize, Serialize};
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EncodeRequest {
    pub input_path: String,
    pub output_path: String,
    pub format: String,
    pub video_codec: String,
    pub crf: String,
    pub video_bitrate: String,
    pub fps: String,
    pub preset: String,
    pub bit_depth: String,
    pub chroma: String,
    pub extra_video_args: String,
    pub trim_start: String,
    pub trim_end: String,
    pub audio_codec: String,
    pub audio_bitrate: String,
    pub audio_channels: String,
    pub sample_rate: String,
    pub volume_db: String,
    pub loudnorm: bool,
    pub sub_path: String,
    pub sub_mode: u8,
    pub sub_font_size: String,
    pub sub_color: String,
    pub sub_delay: String,
    pub sub_lang: String,
    #[serde(default)]
    pub selected_audio_tracks: Vec<usize>,
    #[serde(default)]
    pub embedded_sub_mode: String,
    #[serde(default)]
    pub embedded_sub_index: usize,
    #[serde(default)]
    pub selected_sub_tracks: Vec<usize>,
    #[serde(default)]
    pub fonts_dir: String,
    pub vf_chain: String,
    pub af_chain: String,
    pub extra_global_args: String,
    pub is_arabic: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommandResult {
    pub args: Vec<String>,
    pub preview: String,
    pub warnings: Vec<String>,
}

pub fn parse_shell_args(cmd: &str) -> Vec<String> {
    let mut args = Vec::new();
    let mut current = String::new();
    let mut in_quotes = false;
    let mut quote_char = '"';
    for c in cmd.chars() {
        if in_quotes {
            if c == quote_char {
                in_quotes = false;
            } else {
                current.push(c);
            }
        } else if c == '"' || c == '\'' {
            in_quotes = true;
            quote_char = c;
        } else if c.is_whitespace() {
            if !current.is_empty() {
                args.push(current.clone());
                current.clear();
            }
        } else {
            current.push(c);
        }
    }
    if !current.is_empty() {
        args.push(current);
    }
    args
}

pub fn format_cmd_preview(args: &[String]) -> String {
    let formatted: Vec<String> = args
        .iter()
        .map(|a| {
            if a.contains(' ') || a.contains('[') || a.contains(']') || a.contains('(') || a.contains(')') {
                format!("\"{}\"", a)
            } else {
                a.clone()
            }
        })
        .collect();
    format!("ffmpeg {}", formatted.join(" "))
}

pub fn escape_sub(p: &str) -> String {
    p.replace('\\', "/").replace(':', "\\:").replace('\'', "\\'")
}

pub fn check_compatibility(fmt_raw: &str, vcodec_raw: &str, acodec_raw: &str, is_ar: bool) -> Vec<String> {
    let mut warns = Vec::new();
    let fmt = fmt_raw.trim().to_lowercase();
    let vc = vcodec_raw.split_whitespace().next().unwrap_or("").to_lowercase();
    let ac = acodec_raw.split_whitespace().next().unwrap_or("").to_lowercase();

    if !vc.is_empty() && !vc.starts_with("none") {
        if (vc == "libvpx" || vc.contains("vp8")) && fmt != "webm" && fmt != "mkv" {
            warns.push(if is_ar {
                format!("⚠️ ترميز VP8 يتطلب حاوية WebM أو MKV (حاوية {} لا تدعمه).", fmt.to_uppercase())
            } else {
                format!("⚠️ VP8 codec requires WebM or MKV container ({} is unsupported).", fmt.to_uppercase())
            });
        } else if fmt == "webm" && !(vc == "libvpx" || vc.contains("vp8") || vc.contains("vp9") || vc.contains("av1")) {
            warns.push(if is_ar { "⚠️ حاوية WebM لا تعمل إلا مع ترميزات الفيديو: VP8 (libvpx) أو VP9 (libvpx-vp9) أو AV1 (libsvtav1/av1_mediacodec) فقط.".into() } else { "⚠️ WebM only works with VP8 (libvpx), VP9 (libvpx-vp9), or AV1 video codecs.".into() });
        } else if fmt == "gif" && vc != "gif" && vc != "copy" {
            warns.push(if is_ar { "⚠️ صيغة GIF المتحركة تتطلب اختيار ترميز gif فقط.".into() } else { "⚠️ GIF format requires the gif encoder.".into() });
        } else if fmt == "apng" && vc != "apng" && vc != "copy" {
            warns.push(if is_ar { "⚠️ صيغة APNG المتحركة تتطلب اختيار ترميز apng فقط.".into() } else { "⚠️ APNG format requires the apng encoder.".into() });
        }
    }

    if !ac.is_empty() && !ac.starts_with("none") {
        if fmt == "webm" && !["libopus", "opus", "libvorbis", "vorbis"].contains(&ac.as_str()) {
            warns.push(if is_ar { "⚠️ حاوية WebM لا تعمل إلا مع ترميزات الصوت: libopus أو vorbis فقط (أو اختر none بدون صوت).".into() } else { "⚠️ WebM only works with libopus or vorbis audio codecs (or none).".into() });
        } else if (fmt == "mp4" || fmt == "m4a")
            && ac != "copy"
            && !["aac", "libmp3lame", "mp3", "ac3", "eac3", "alac", "flac", "libopus", "opus", "dts"].contains(&ac.as_str())
        {
            warns.push(if is_ar { "⚠️ حاوية MP4/M4A لا تدعم ترميز الصوت المختار (يفضّل aac أو libopus أو ac3).".into() } else { "⚠️ MP4/M4A container does not support this audio codec (use aac, libopus, or ac3).".into() });
        } else if fmt == "mov"
            && ac != "copy"
            && !["aac", "alac", "pcm_s16le", "pcm_s24le", "ac3", "eac3", "libmp3lame", "mp3"].contains(&ac.as_str())
        {
            warns.push(if is_ar { "⚠️ حاوية MOV لا تدعم ترميز الصوت المختار مثل libopus (يفضّل aac أو alac أو pcm_s16le).".into() } else { "⚠️ MOV container does not support this audio codec such as libopus (use aac, alac, or pcm_s16le).".into() });
        }
    }
    warns
}

pub fn build_ffmpeg_command(req: &EncodeRequest) -> CommandResult {
    let mut args = vec!["-y".to_string()];
    let eg = req.extra_global_args.trim();
    if !eg.is_empty() {
        args.extend(parse_shell_args(eg));
    }

    let mut vc = req.video_codec.split_whitespace().next().unwrap_or("copy").to_string();
    let fmt_l = req.format.trim().to_lowercase();
    let sp = req.sub_path.trim();
    let sm = req.sub_mode;
    let es_mode = req.embedded_sub_mode.trim();
    let has_emb_burn = sm == 1 && sp.is_empty() && (!req.selected_sub_tracks.is_empty() || es_mode == "all");
    if vc == "copy" {
        if fmt_l == "gif" { vc = "gif".to_string(); }
        else if fmt_l == "apng" { vc = "apng".to_string(); }
        else if fmt_l == "webp" { vc = "libwebp".to_string(); }
        else if fmt_l == "avif" { vc = "libsvtav1".to_string(); }
        else if !req.vf_chain.trim().is_empty() || (sm == 1 && (!sp.is_empty() || has_emb_burn)) {
            vc = "libx264".to_string();
        }
    }



    if !req.trim_start.trim().is_empty() && !eg.contains("-ss") {
        args.extend(["-ss".into(), req.trim_start.trim().to_string()]);
    }
    if !req.trim_end.trim().is_empty() && !eg.contains("-to") {
        args.extend(["-to".into(), req.trim_end.trim().to_string()]);
    }

    args.extend(["-probesize".into(), "5M".into(), "-analyzeduration".into(), "5M".into(), "-i".into(), req.input_path.clone()]);

    let is_audio_only_fmt = ["mp3", "m4a", "flac", "wav", "opus", "ogg", "aac", "ac3", "eac3", "dts", "aiff", "wma", "wv", "tta", "caf"].contains(&fmt_l.as_str());
    let is_anim_fmt = ["gif", "webp", "apng", "avif"].contains(&fmt_l.as_str());

    if !is_audio_only_fmt && !is_anim_fmt && sm == 2 && !sp.is_empty() {
        if !req.sub_delay.trim().is_empty() {
            args.extend(["-itsoffset".into(), req.sub_delay.trim().to_string()]);
        }
        args.extend(["-i".into(), sp.to_string()]);
    }
    if is_audio_only_fmt {
        vc = "none".to_string();
    }
    let vc_low = vc.to_lowercase();
    let is_hw = vc_low.ends_with("_mediacodec");

    if vc_low.starts_with("none") {
        args.push("-vn".to_string());
    } else {
        args.extend(["-c:v".into(), vc.clone()]);
        let q_val = req.crf.trim();
        let can_use_q = !q_val.is_empty()
            && vc_low != "copy"
            && !vc_low.starts_with("prores")
            && !vc_low.starts_with("ffv1")
            && vc_low != "gif"
            && vc_low != "libwebp"
            && vc_low != "apng";
        if can_use_q {
            if is_hw {
                if req.video_bitrate.trim().is_empty() {
                    let crf_num = q_val.parse::<f32>().unwrap_or(22.0_f32);
                    let mapped_br = if crf_num <= 16.0 {
                        "6000k"
                    } else if crf_num <= 18.0 {
                        "5000k"
                    } else if crf_num <= 20.0 {
                        "4000k"
                    } else if crf_num <= 22.0 {
                        "3000k"
                    } else if crf_num <= 25.0 {
                        "2000k"
                    } else if crf_num <= 29.0 {
                        "1500k"
                    } else {
                        "1000k"
                    };
                    args.extend(["-b:v".into(), mapped_br.into()]);
                }
            } else if vc_low.contains("vp9") {
                args.extend(["-crf".into(), q_val.to_string()]);
                if req.video_bitrate.trim().is_empty() {
                    args.extend(["-b:v".into(), "0".into()]);
                }
            } else if vc_low.contains("vpx") {
                args.extend(["-crf".into(), q_val.to_string()]);
                if req.video_bitrate.trim().is_empty() {
                    args.extend(["-b:v".into(), "10M".into()]);
                }
            } else if vc_low == "mpeg4" || vc_low == "mpeg2video" || vc_low == "wmv2" {
                let crf_num = q_val.parse::<f32>().unwrap_or(22.0_f32).clamp(0.0_f32, 63.0_f32);
                let qscale = ((crf_num / 4.2_f32).round() as u32).clamp(2, 31);
                args.extend(["-q:v".into(), qscale.to_string()]);
            } else {
                args.extend(["-crf".into(), q_val.to_string()]);
            }
        }
        let vb = req.video_bitrate.trim();
        if !vb.is_empty() && vc_low != "copy" {
            let vb_fmt = if vb.chars().all(|c| c.is_ascii_digit()) { format!("{}k", vb) } else { vb.to_string() };
            args.extend(["-b:v".into(), vb_fmt]);
        }
        if !req.fps.trim().is_empty() {
            args.extend(["-r".into(), req.fps.trim().to_string()]);
        }

        let p_val = req.preset.split_whitespace().next().unwrap_or("").trim();
        if !p_val.is_empty() && p_val != "Default" && p_val != "افتراضي" && !is_hw {
            if vc_low.contains("vpx") || vc_low.contains("aom") {
                args.extend(["-cpu-used".into(), p_val.to_string()]);
            } else if vc_low.contains("rav1e") {
                args.extend(["-speed".into(), p_val.to_string()]);
            } else {
                args.extend(["-preset".into(), p_val.to_string()]);
            }
        }

        let ev = req.extra_video_args.trim();
        if vc_low.starts_with("ffv1") {
            args.extend(["-level".into(), "3".into(), "-slices".into(), "4".into(), "-g".into(), "1".into()]);
        } else if vc_low.starts_with("rawvideo") {
            args.extend(["-pix_fmt".into(), "yuv420p".into()]);
        } else if vc_low.starts_with("prores") {
            let prof = if req.video_codec.contains("Proxy") { "0" }
                else if req.video_codec.contains("LT") { "1" }
                else if req.video_codec.contains("Standard") { "2" }
                else if req.video_codec.contains("4444") { "4" }
                else { "3" };
            if !ev.contains("-profile") {
                args.extend(["-profile:v".into(), prof.into()]);
            }
            if !ev.contains("-pix_fmt") {
                let pf = if prof == "4" || req.chroma == "444" { "yuva444p10le" } else { "yuv422p10le" };
                args.extend(["-pix_fmt".into(), pf.into()]);
            }
        } else if vc_low != "copy" && !ev.contains("-pix_fmt") {
            let sub = match req.chroma.as_str() {
                "422" => "422",
                "444" => "444",
                _ => "420",
            };
            let is_10 = req.bit_depth == "10";
            if is_hw && is_10 && !ev.contains("-profile") {
                if vc_low.contains("hevc") {
                    args.extend(["-profile:v".into(), "main10".into()]);
                } else if vc_low.contains("av1") {
                    args.extend(["-profile:v".into(), "main".into()]);
                }
            }
            if vc_low.contains("_vulkan") {
                args.extend(["-pix_fmt".into(), "vulkan".into()]);
            } else {
                let pf = if is_hw {
                    if is_10 && !vc_low.contains("264") { "p010le".to_string() } else { "nv12".to_string() }
                } else if is_10 {
                    format!("yuv{}p10le", sub)
                } else {
                    format!("yuv{}p", sub)
                };
                args.extend(["-pix_fmt".into(), pf]);
            }
        }

        let vf_text = req.vf_chain.trim();
        if !ev.contains("-colorspace") {
            if vf_text.contains("smpte2084") && !vf_text.contains("tonemapping=") && !vf_text.contains("tonemap=") && !vf_text.contains("t=bt709") {
                args.extend([
                    "-colorspace".into(), "bt2020nc".into(),
                    "-color_primaries".into(), "bt2020".into(),
                    "-color_trc".into(), "smpte2084".into(),
                ]);
                if vc_low.contains("svtav1") && !ev.contains("-svtav1-params") {
                    args.extend([
                        "-svtav1-params".into(),
                        "enable-hdr=1:color-primaries=9:transfer-characteristics=16:matrix-coefficients=9:mastering-display=G(0.265,0.690)B(0.150,0.060)R(0.680,0.320)WP(0.3127,0.3290)L(1000.0,0.0001):content-light=1000,400".into(),
                    ]);
                } else if vc_low.contains("265") && !is_hw && !ev.contains("-x265-params") {
                    args.extend([
                        "-x265-params".into(),
                        "hdr-opt=1:repeat-headers=1:colorprim=bt2020:transfer=smpte2084:colormatrix=bt2020nc:master-display=G(13250,34500)B(7500,3000)R(34000,16000)WP(15635,16450)L(10000000,1):max-cll=1000,400".into(),
                    ]);
                }
            } else if vf_text.contains("bt2020") && !vf_text.contains("t=bt709") && !vf_text.contains("tonemap") {
                args.extend([
                    "-colorspace".into(), "bt2020nc".into(),
                    "-color_primaries".into(), "bt2020".into(),
                    "-color_trc".into(), "bt2020-10".into(),
                ]);
            } else if vf_text.contains("tonemap=") || vf_text.contains("tonemapping=") || vf_text.contains("bt709") {
                args.extend([
                    "-colorspace".into(), "bt709".into(),
                    "-color_primaries".into(), "bt709".into(),
                    "-color_trc".into(), "bt709".into(),
                ]);
            }
        }
        if !ev.is_empty() {
            args.extend(parse_shell_args(ev));
        }
    }

    let ac = if is_anim_fmt {
        "none".to_string()
    } else {
        req.audio_codec.split_whitespace().next().unwrap_or("copy").to_string()
    };
    let ac_low = ac.to_lowercase();
    if ac_low.starts_with("none") {
        args.push("-an".to_string());
    } else {
        let final_ac = if ac_low == "opus" { "libopus".to_string() } else if ac_low == "vorbis" { "libvorbis".to_string() } else if ac_low == "dts" { "dca".to_string() } else { ac.clone() };
        args.extend(["-c:a".into(), final_ac.clone()]);
        if ac_low != "copy" {
            let ab = req.audio_bitrate.trim();
            if !ab.is_empty() {
                let ab_fmt = if ab.chars().all(|c| c.is_ascii_digit()) { format!("{}k", ab) } else { ab.to_string() };
                args.extend(["-b:a".into(), ab_fmt]);
            }
            if !req.sample_rate.trim().is_empty() {
                args.extend(["-ar".into(), req.sample_rate.trim().to_string()]);
            }
            let ch = req.audio_channels.trim();
            if !ch.is_empty() {
                if ch == "2.1" {
                    args.extend(["-channel_layout".into(), "2.1".into()]);
                } else if ch == "6.1" {
                    args.extend(["-channel_layout".into(), "6.1".into()]);
                } else {
                    args.extend(["-ac".into(), ch.to_string()]);
                }
                if final_ac == "libopus" && ch != "1" && ch != "2" {
                    args.extend(["-mapping_family".into(), "1".into()]);
                }
            }
        }
    }

    let mut vfs = Vec::new();
    if !req.vf_chain.trim().is_empty() {
        let mut chain = req.vf_chain.trim().to_string();

        vfs.push(chain);
    }
    if sm == 1 && (!sp.is_empty() || has_emb_burn) {
        let mut opts = Vec::new();
        let fdir = if req.fonts_dir.trim().is_empty() { "/system/fonts" } else { req.fonts_dir.trim() };
        opts.push(format!("fontsdir='{}'", escape_sub(fdir)));
        let mut st = Vec::new();
        if !req.sub_font_size.trim().is_empty() {
            st.push(format!("FontSize={}", req.sub_font_size.trim()));
        }
        if !req.sub_color.trim().is_empty() {
            st.push(format!("PrimaryColour={}", req.sub_color.trim()));
        }
        if !st.is_empty() {
            opts.push(format!("force_style='{}'", st.join(",")));
        }
        let base_sub = if !sp.is_empty() {
            format!("subtitles='{}'", escape_sub(sp))
        } else {
            let si = req.selected_sub_tracks.first().copied().unwrap_or(req.embedded_sub_index);
            format!("subtitles='__EMB_SUB_{}__'", si)
        };
        vfs.push(format!("{}:{}", base_sub, opts.join(":")));
    }
    if !is_audio_only_fmt && !vfs.is_empty() {
        args.extend(["-vf".into(), vfs.join(",")]);
    }

    let mut afs = Vec::new();
    if !is_anim_fmt && !ac_low.starts_with("none") && ac_low != "copy" {
        if !req.volume_db.trim().is_empty() {
            let v = req.volume_db.trim();
            afs.push(if v.to_lowercase().ends_with("db") {
                format!("volume={}", v)
            } else {
                format!("volume={}dB", v)
            });
        }
        if req.loudnorm {
            afs.push("loudnorm".to_string());
        }
    }
    if !is_anim_fmt && !req.af_chain.trim().is_empty() {
        afs.push(req.af_chain.trim().to_string());
    }
    if !afs.is_empty() {
        args.extend(["-af".into(), afs.join(",")]);
    }

    let ext = req.format.trim().to_lowercase();
    let sub_codec = if ext == "mp4" || ext == "mov" { "mov_text" } else { "copy" };
    let has_custom_audio = !is_anim_fmt && !ac_low.starts_with("none") && !req.selected_audio_tracks.is_empty();
    let has_ext_softsub = !is_audio_only_fmt && !is_anim_fmt && sm == 2 && !sp.is_empty();

    if is_audio_only_fmt {
        if has_custom_audio {
            for idx in &req.selected_audio_tracks {
                args.extend(["-map".into(), format!("0:a:{}", idx)]);
            }
        }
    } else if is_anim_fmt {
        args.push("-sn".into());
    } else {
        if sm == 1 {
            args.extend(["-map_chapters".into(), "-1".into()]);
        }

        if has_custom_audio || has_ext_softsub || (sm != 1 && (es_mode == "all" || !req.selected_sub_tracks.is_empty())) {
            if !vc_low.starts_with("none") {
                args.extend(["-map".into(), "0:v:0".into()]);
            }
            if !ac_low.starts_with("none") {
                if has_custom_audio {
                    for idx in &req.selected_audio_tracks {
                        args.extend(["-map".into(), format!("0:a:{}", idx)]);
                    }
                } else {
                    args.extend(["-map".into(), "0:a?".into()]);
                }
            }
            if sm != 1 {
                if es_mode == "all" {
                    args.extend(["-map".into(), "0:s?".into(), "-c:s".into(), sub_codec.into()]);
                } else if !req.selected_sub_tracks.is_empty() {
                    for s_idx in &req.selected_sub_tracks {
                        args.extend(["-map".into(), format!("0:s:{}", s_idx)]);
                    }
                    args.extend(["-c:s".into(), sub_codec.into()]);
                }
                if ext == "mkv" && (es_mode == "all" || !req.selected_sub_tracks.is_empty()) {
                    args.extend(["-map".into(), "0:t?".into(), "-c:t".into(), "copy".into()]);
                }
            }
            if has_ext_softsub {
                args.extend(["-map".into(), "1:0".into(), "-c:s".into(), sub_codec.into()]);
                if !req.sub_lang.trim().is_empty() {
                    args.extend(["-metadata:s:s:0".into(), format!("language={}", req.sub_lang.trim())]);
                }
            }
        }
        if es_mode == "none" || sm == 1 {
            args.push("-sn".into());
        }
    }

    let fmt_out = req.format.trim().to_lowercase();
    if ["gif", "webp", "apng", "avif"].contains(&fmt_out.as_str()) {
        if !args.iter().any(|x| x == "-an") { args.push("-an".into()); }
        if !args.iter().any(|x| x == "-loop") { args.extend(["-loop".into(), "0".into()]); }
        if fmt_out == "apng" && !args.iter().any(|x| x == "-plays") { args.extend(["-plays".into(), "0".into()]); }
    } else if (fmt_out == "mp4" || fmt_out == "mov") && !req.extra_global_args.contains("movflags") && !req.extra_video_args.contains("movflags") {
        args.extend(["-movflags".into(), "+faststart".into()]);
    }
    args.extend(["-max_muxing_queue_size".into(), "8192".into()]);
    args.push(req.output_path.clone());
    let warnings = check_compatibility(&req.format, &vc, &ac, req.is_arabic);
    let preview = format_cmd_preview(&args);
    CommandResult { args, preview, warnings }
}

#[no_mangle]
pub extern "C" fn ffmpeg_studio_build_json(req_json: *const c_char) -> *mut c_char {
    if req_json.is_null() {
        return std::ptr::null_mut();
    }
    let raw = unsafe { CStr::from_ptr(req_json) }.to_string_lossy();
    let out_json = match serde_json::from_str::<EncodeRequest>(&raw) {
        Ok(req) => serde_json::to_string(&build_ffmpeg_command(&req)).unwrap_or_else(|_| "{}".into()),
        Err(e) => format!(r#"{{"args":[],"preview":"","warnings":["JSON error: {}"]}}"#, e),
    };
    CString::new(out_json).map(|c| c.into_raw()).unwrap_or(std::ptr::null_mut())
}

#[no_mangle]
pub extern "C" fn ffmpeg_studio_free_str(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe { let _ = CString::from_raw(ptr); }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_req() -> EncodeRequest {
        EncodeRequest {
            input_path: "/storage/emulated/0/Movies/in.mp4".into(),
            output_path: "/storage/emulated/0/Movies/out.mkv".into(),
            format: "mkv".into(),
            video_codec: "libsvtav1".into(),
            crf: "28".into(),
            video_bitrate: "".into(),
            fps: "".into(),
            preset: "8".into(),
            bit_depth: "10".into(),
            chroma: "420".into(),
            extra_video_args: "".into(),
            trim_start: "".into(),
            trim_end: "".into(),
            audio_codec: "libopus".into(),
            audio_bitrate: "256k".into(),
            audio_channels: "6".into(),
            sample_rate: "48000".into(),
            volume_db: "".into(),
            loudnorm: false,
            sub_path: "".into(),
            sub_mode: 0,
            sub_font_size: "".into(),
            sub_color: "".into(),
            sub_delay: "".into(),
            sub_lang: "".into(),
            vf_chain: "zscale=tin=bt709:pin=bt709:min=bt709:rin=tv:t=smpte2084:p=bt2020:m=bt2020nc:r=tv:npl=100".into(),
            af_chain: "".into(),
            extra_global_args: "".into(),
            is_arabic: true,
            selected_audio_tracks: vec![],
            embedded_sub_mode: "default".into(),
            embedded_sub_index: 0,
            fonts_dir: "".into(),
            selected_sub_tracks: vec![],
        }
    }

    #[test]
    fn test_hdr10_svtav1_and_surround() {
        let res = build_ffmpeg_command(&sample_req());
        assert!(res.warnings.is_empty());
        assert!(res.preview.contains("-c:v libsvtav1 -crf 28 -preset 8 -pix_fmt yuv420p10le"));
        assert!(res.preview.contains("enable-hdr=1:color-primaries=9"));
        assert!(res.preview.contains("-c:a libopus -b:a 256k -ar 48000 -ac 6 -mapping_family 1"));
    }

    #[test]
    fn test_mediacodec_10bit() {
        let mut r = sample_req();
        r.video_codec = "hevc_mediacodec".into();
        let res = build_ffmpeg_command(&r);
        assert!(res.preview.contains("-c:v hevc_mediacodec -b:v 1500k -profile:v main10 -pix_fmt p010le"));
    }
}
