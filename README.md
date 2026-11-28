# ViePN LIVE Studio 1.5
Bundle ID: vn.viepn.wallai. iOS 17+. XcodeGen + HaishinKit 2.0.1. Build unsigned via Actions; existing signed workflow retained.

New in 1.2: source audio for recorded video via timestamp-rebased PCM decoding (select video OR microphone), video loop, audio gain for supported PCM formats, manual replay trim/export MP4 with 15/30/60s range shortcuts, local visual preset, watermark text, face-region exposure, thermal effect bypass and bitrate target cap. Uses authorized RTMP stream key and labels prerecorded content. All replay files are local. No automatic TikTok upload or live permission bypass.

Limitations: video+mic simultaneous mixer and advanced EQ/voice effects, screen broadcast extension, multi-camera, automatic highlight, instant rolling replay, reconnect, remote control, AI director and 3D studio remain pending. No TikTok partner APIs for gifts, PK or shopping. Device and TikTok end-to-end validation required. Media audio resampling/source transitions require real device testing. Keep app foreground.

1.3: opt-in instant replay rolling 10s segments (last ~80s), save up to 15/30/60s while streaming, local export, automatically disables on serious thermal state; face tracking crop, solid virtual background. Requires real iPhone performance validation. Rolling recording uses extra encoder. Previous pending features list excludes instant replay.

1.4: microphone PCM low-cut/gate/compression presets, opt-in retry on RTMP disconnect, FPS-based bitrate adjustment (not a bandwidth estimator), local rule-based director hints. No cloud LLM or simultaneous audio mixing. Reconnection can start a separate LIVE on some endpoints. All device behavior needs validation.

## TikTok Connect (1.5)
Open official LIVE Producer in SFSafariViewController, or external browser. Copy server URL and key using TikTok's official controls. Use the system PasteButton for each field or a labelled pair. Confirm save to store both fields in a device-only Keychain item accessible only while unlocked; restored on launch and removable in the app. No website JS injection, cookie extraction, password handling, clipboard polling or OAuth claim. TikTok may require desktop or account eligibility; a saved key may expire. Never commit real credentials. No publish is triggered by import/save.
