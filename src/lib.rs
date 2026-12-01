#[cfg(target_os = "android")]
#[unsafe(no_mangle)]
fn android_main(android_app: android_activity::AndroidApp) {
    use std::env::set_var;

    use android_logger::FilterBuilder;
    use iced::window::Level;

    unsafe {
        set_var("RUST_BACKTRACE", "1");
    }

    android_logger::init_once(
        android_logger::Config::default()
            .with_max_level(LevelFilter::Trace)
            .with_filter(FilterBuilder::new().filter_level(LevelFilter::Warn).build()),
    );

    iced::application(app::init, app::update, app::view)
        .title(option_env!("VID_LAUNCHER_TITLE").unwrap_or("vid-launcher-debug"))
        .run_android(android_app)
        .expect("Couldn't start android app");
}
