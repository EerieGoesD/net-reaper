mod commands;
mod download;
mod native_host_register;
mod pipe;

use download::DownloadManager;

pub fn run() {
    use_bundled_ffmpeg();
    // Register native messaging host before starting the UI
    // so the browser extension can connect immediately
    native_host_register::register();

    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_shell::init())
        .plugin(tauri_plugin_clipboard_manager::init())
        .manage(DownloadManager::new())
        .invoke_handler(tauri::generate_handler![
            commands::add_download,
            commands::start_queued_download,
            commands::pause_download,
            commands::resume_download,
            commands::retry_download,
            commands::cancel_download,
            commands::remove_download,
            commands::get_downloads,
            commands::resolve_filename,
            commands::get_default_download_dir,
            commands::show_in_folder,
            commands::set_speed_limit,
            commands::set_segments,
            commands::get_segments,
            commands::check_ffmpeg,
        ])
        .setup(|app| {
            let handle = app.handle().clone();
            std::thread::spawn(move || {
                let rt = tokio::runtime::Runtime::new().expect("Failed to create tokio runtime");
                rt.block_on(pipe::start_pipe_listener(handle));
            });
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}

/// The FFmpeg that ships inside the app (an "ffmpeg" folder next to the exe,
/// put there by scripts/build-msix.ps1) is used when the user has none of
/// their own: it goes at the END of PATH, so an FFmpeg the user installed
/// still comes first (their own build replaces ours, as the LGPL asks).
/// Every place that runs "ffmpeg" or "ffprobe" goes through PATH.
fn use_bundled_ffmpeg() {
    let Ok(exe) = std::env::current_exe() else { return };
    let Some(dir) = exe.parent() else { return };
    let ff = dir.join("ffmpeg");
    let name = if cfg!(windows) { "ffmpeg.exe" } else { "ffmpeg" };
    if !ff.join(name).is_file() {
        return;
    }
    let sep = if cfg!(windows) { ";" } else { ":" };
    let old = std::env::var("PATH").unwrap_or_default();
    std::env::set_var("PATH", format!("{}{}{}", old, sep, ff.display()));
}
