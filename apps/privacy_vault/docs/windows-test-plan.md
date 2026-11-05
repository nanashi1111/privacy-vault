# Privacy Vault: kế hoạch build và test trên Windows

> Trạng thái: **chưa từng build trên Windows**. Phần native C++ của runner (`windows/runner/flutter_window.cpp`) mới được viết, chưa qua compiler lần nào.
> Phạm vi: Windows 10 22H2 và Windows 11 (23H2/24H2/25H2), x64 là chính, ARM64 là phụ.
> Tài liệu này dùng cho người cài môi trường, build lần đầu, chạy test thủ công và chốt release.

---

## 0. Tóm tắt rủi ro (đọc trước)

| # | Rủi ro | Mức | Kiểm tra ở mục |
|---|--------|-----|----------------|
| R1 | `flutter_window.cpp` chưa compile: MethodChannel, `WTSRegisterSessionNotification`, `SetWindowDisplayAffinity`, link `wtsapi32.lib` | Cao | §2.3 |
| R2 | `media_kit_libs_windows_video` tải libmpv/ANGLE trong lúc CMake chạy. Lỗi mạng, proxy hoặc AV sẽ làm build fail | Cao | §2.4 |
| R3 | Capture protection (`WDA_EXCLUDEFROMCAPTURE`) không chặn được mọi công cụ, ví dụ capture qua driver, camera chụp màn hình hoặc VM | Cao (kỳ vọng sai) | §4.1 |
| R4 | `PV_SELFTEST_CLIPS` tách bằng `':'`, nên **hỏng với đường dẫn `C:\...`** | Trung bình (chỉ debug) | §8 |
| R5 | Vault mặc định nằm trong `%APPDATA%` (**Roaming**). Profile roaming trong domain doanh nghiệp sẽ sync cả GB dữ liệu. Nếu đóng gói MSIX, AppData bị ảo hoá và **bị xoá khi gỡ app** | Cao | §4.4, §8 |
| R6 | Thư mục plaintext tạm `%TEMP%\privacy_vault_plain` dùng chung `GetTempPath`, không riêng app, có thể bị Defender quét hoặc khoá file lúc xoá | Trung bình | §4.3 |
| R7 | Loopback HTTP server bị firewall hoặc AV chặn, hoặc có prompt firewall | Trung bình | §4.6 |
| R8 | Global hotkey `Ctrl+Shift+L` có thể trùng với app khác, khi đó đăng ký fail không báo (chỉ `debugPrint`) | Thấp | §4.8 |
| R9 | ARM64: chưa rõ media_kit có libmpv ARM64 native không, có thể phải chạy x64 qua emulation | Trung bình | §1.2 |

---

## 1. Môi trường

### 1.1 Máy test tối thiểu

| Máy | OS | Kiến trúc | Ghi chú |
|-----|----|-----------|---------|
| W10 | Windows 10 22H2 (build 19045) | x64 | Bản Win10 cuối. Hết hỗ trợ thường từ 10/2025, nhưng người dùng vẫn còn nhiều (ESU). `WDA_EXCLUDEFROMCAPTURE` có từ 2004 trở lên |
| W11 | Windows 11 24H2 hoặc 25H2 | x64 | Máy chính. Có Windows Hello (vân tay hoặc khuôn mặt hoặc PIN) |
| W11-ARM | Windows 11 trên Snapdragon X | ARM64 | Phụ, xem §1.2 |
| VM | Windows 11 trên Hyper-V hoặc Parallels | x64/ARM64 | Hợp với test "máy sạch" (SmartScreen, VC++ runtime). **Không** dùng để kết luận về capture protection |

Cần có ít nhất:
- 1 máy có **2 màn hình khác DPI** (ví dụ laptop 150% và màn ngoài 100%).
- 1 tài khoản **Standard user** và 1 tài khoản **Administrator**.
- 1 thư mục **OneDrive** đang sync (Files On-Demand bật).

### 1.2 Toolchain

```powershell
# 1. Visual Studio 2022 (Community trở lên) chọn workload "Desktop development with C++"
#    Bắt buộc có: MSVC v143, Windows 11 SDK (10.0.22621+ hoặc 26100), C++ CMake tools for Windows
# 2. Git for Windows
# 3. Flutter 3.44 (stable). Nên dùng fvm cho khớp với máy macOS
flutter --version            # phải ra 3.44.x
flutter config --enable-windows-desktop
flutter doctor -v            # mục "Visual Studio" phải xanh
```

- **Developer Mode** (Settings → System → For developers → Developer Mode = On). Flutter cần quyền tạo symlink cho plugin; nếu thiếu, `flutter pub get` báo *"Building with plugins requires symlink support"*.
- Bật Long Paths để clone hoặc build không lỗi đường dẫn dài (cần admin):
  ```powershell
  New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force
  git config --system core.longpaths true
  ```
- Đặt repo ở đường dẫn ngắn, không dấu, không nằm trong OneDrive, ví dụ `C:\src\calcsafe`. Thư mục build trong OneDrive hay bị khoá file.
- Khuyến nghị thêm exclusion cho Defender ở `C:\src` và `%LOCALAPPDATA%\Pub\Cache`, chỉ trên máy dev, để build nhanh hơn. **Không** exclude trên máy test bảo mật (§4.6).

**ARM64:** Flutter build được `windows-arm64` trên host ARM64. Cần kiểm tra:
- `media_kit_libs_windows_video` có tải libmpv ARM64 không. Nếu chỉ có x64 thì build ARM64 sẽ fail lúc link, hoặc thiếu DLL khi chạy. Phương án dự phòng: phát hành bản x64 và để Windows 11 ARM chạy qua emulation (Prism).
- Các plugin native khác (hotkey, tray, window_manager, local_auth, secure storage) build ARM64 được không.
- Kết quả cần ghi lại: `ARM64 native: OK / x64-emulated only`.

### 1.3 Đường dẫn dữ liệu của app trên Windows

| Thứ | Đường dẫn | Nguồn |
|-----|-----------|-------|
| App support (`config.json`, `Vaults\Personal` mặc định) | `%APPDATA%\com.privacyvault\privacy_vault\` | `path_provider_windows` ghép `RoamingAppData\CompanyName\ProductName` từ VERSIONINFO trong `windows/runner/Runner.rc` (`CompanyName = "com.privacyvault"`, `ProductName = "privacy_vault"`) |
| Plaintext tạm | `%TEMP%\privacy_vault_plain\<randomId>\` | `PlainTemp` trong `lib/services/platform_services.dart` (`getTemporaryDirectory()` là `GetTempPath`) |
| Bí mật biometric (`pv.device.<vaultId>`) | Credential Manager, và/hoặc file `*.secure` trong app support (xem §4.4) | `flutter_secure_storage_windows` 4.2.x |
| Restore backup mặc định | `%APPDATA%\com.privacyvault\privacy_vault\Vaults\Restored <stamp>` | `onboarding_screen.dart` |

> Nguồn: mã `path_provider_windows` (`_getApplicationSpecificSubdirectory`, `_sanitizedDirectoryName`): https://github.com/flutter/packages/blob/main/packages/path_provider/path_provider_windows/lib/src/path_provider_windows_real.dart
> Ghi chú: nếu sau này đổi `CompanyName` hoặc `ProductName` trong `Runner.rc` (ví dụ thành "Privacy Vault") thì thư mục dữ liệu đổi theo, và người dùng cũ sẽ "mất" vault mặc định. Phải chốt giá trị này **trước** release đầu tiên.

---

## 2. Build lần đầu

### 2.1 Các bước

```powershell
cd C:\src\calcsafe\apps\privacy_vault
flutter clean
flutter pub get
flutter analyze lib test
flutter test                               # test Dart thuần, chạy cả vault_core
cd ..\..\packages\vault_core; dart test; cd ..\..\apps\privacy_vault

flutter build windows --debug -v *> build_debug.log
flutter run -d windows                     # chạy thử
flutter build windows --release -v *> build_release.log
# Output: build\windows\x64\runner\Release\privacy_vault.exe (+ DLL + data\)
```

### 2.2 Thứ tự kiểm tra rủi ro build (làm theo đúng thứ tự)

- [ ] **Bước A: CMake configure.** Xem log có tải được libmpv/ANGLE của media_kit không (§2.4).
- [ ] **Bước B: compile runner C++** (§2.3).
- [ ] **Bước C: compile plugin.** Gồm `hotkey_manager_windows` 0.2.0, `tray_manager`, `window_manager`, `desktop_drop`, `file_selector_windows`, `flutter_secure_storage_windows` 4.2.2, `local_auth_windows` 2.0.2, `url_launcher_windows`.
- [ ] **Bước D: link.** Kiểm tra `wtsapi32.lib`, `dwmapi.lib`.
- [ ] **Bước E: chạy.** Cửa sổ có hiện, tray icon có hiện, có crash lúc `MediaKit.ensureInitialized()` không.

### 2.3 Runner C++ chưa compile: những chỗ cần soi

File: `windows/runner/flutter_window.cpp`, `flutter_window.h`, `CMakeLists.txt`.

| Điểm | Lỗi có thể gặp | Cách xử lý gợi ý |
|------|----------------|------------------|
| `#include <flutter/standard_method_codec.h>`, `flutter::MethodChannel` | Thiếu include `<flutter/method_channel.h>` trong header, hoặc khai báo member `native_channel_` sai kiểu | Kiểm tra `flutter_window.h` đã include `<flutter/method_channel.h>` và `<flutter/encodable_value.h>` |
| `std::get_if<bool>(call.arguments())` | `arguments()` có thể là `nullptr` khi Dart gọi không truyền tham số, khi đó `get_if` nhận nullptr và trả nullptr. Code hiện xử lý đúng, nhưng cần test case gọi `null` | Test gọi `setContentProtection` với `true`/`false` |
| `WTSRegisterSessionNotification` trong `SetUpNativeChannel()` | Gọi trong `OnCreate` là đúng, vì HWND đã có. Cần thêm `#include <windows.h>` trước `<wtsapi32.h>` nếu báo lỗi kiểu | Thường `win32_window.h` đã kéo `windows.h` vào |
| `WM_WTSSESSION_CHANGE`, `WTS_SESSION_LOCK` | Có trong `<winuser.h>`/`<wtsapi32.h>` | |
| `PBT_APMSUSPEND` | Có trong `<winuser.h>` | Lưu ý: máy **Modern Standby (S0ix)** thường **không** gửi `PBT_APMSUSPEND`. Khi đó app dựa vào clock-jump detection trong Dart (§4.2) |
| `WDA_EXCLUDEFROMCAPTURE` | SDK cũ chưa có, code đã `#define 0x11` | |
| Thứ tự xử lý message | `HandleTopLevelWindowProc` của Flutter hoặc plugin (window_manager) có thể *consume* message trước switch. Nếu `window_manager` trả result cho `WM_POWERBROADCAST` thì event không tới được | Test thật §4.2. Nếu mất event, chuyển xử lý lên **trước** `HandleTopLevelWindowProc` |
| `InvokeMethod` từ WndProc | Chạy trên platform thread, ổn | |
| `OnDestroy` gọi `WTSUnRegisterSessionNotification` | Nếu `GetHandle()` đã null thì vô hại | |

### 2.4 media_kit (libmpv)

- `media_kit_libs_windows_video` 1.0.11 tải archive libmpv và ANGLE trong CMake (từ GitHub releases), rồi copy DLL vào thư mục Release.
- Build fail kiểu `file DOWNLOAD ... status 6/7/28` là do mạng, proxy hoặc firewall công ty. Cách xử lý: set `HTTPS_PROXY`, hoặc tải tay archive vào thư mục cache build theo README của package.
- Sau khi build, kiểm tra trong `build\windows\x64\runner\Release\` có `libmpv-2.dll` (hoặc tên tương đương), các DLL ANGLE (`libEGL.dll`, `libGLESv2.dll`) và `zlib*.dll` nếu có.
- **Máy sạch:** copy nguyên thư mục Release sang VM chưa cài VS rồi chạy. Nếu báo thiếu `MSVCP140.dll`/`VCRUNTIME140.dll` thì installer phải kèm VC++ Redistributable, hoặc copy các DLL app-local (Flutter đã copy một phần; cần xác nhận).

### 2.5 Plugin khác

| Plugin | Cần xác nhận |
|--------|--------------|
| `hotkey_manager` (0.2.x, `hotkey_manager_windows` 0.2.0) | Đăng ký `RegisterHotKey` với `MOD_CONTROL|MOD_SHIFT` + L. App đã gọi `hotKeyManager.unregisterAll()` lúc khởi động |
| `tray_manager` | Icon `assets/tray/tray.ico` phải là ICO nhiều size (16/20/24/32/48). Click trái để hiện cửa sổ, click phải để mở menu (code đã phân nhánh Windows) |
| `flutter_secure_storage` 11.x (`_windows` 4.2.2) | Ghi được, đọc lại được sau khi restart, xoá được (§4.4) |
| `local_auth` 3.x (`_windows` 2.0.2) | Dùng `UserConsentVerifier`. `biometricOnly: false` cho phép dùng PIN Windows Hello. Với máy không có Hello, `available()` phải trả false và UI ẩn tuỳ chọn |
| `desktop_drop` | Kéo file từ Explorer vào app. Lưu ý: **không kéo được giữa tiến trình admin và non-admin** (UIPI) |
| `file_selector` | Hộp thoại chọn file/thư mục, đường dẫn Unicode |

---

## 3. Ma trận test

### 3.1 Trục

- **OS:** W10 22H2, W11 24H2/25H2, W11 ARM64.
- **DPI:** 100%, 150%, 200% (Settings → Display → Scale).
- **Màn hình:** 1 màn; 2 màn khác DPI (kéo cửa sổ qua lại).
- **User:** Standard; Admin (chạy thường, **không** "Run as administrator"); Admin elevated (chỉ smoke test).
- **Lưu trữ vault:** ổ NTFS nội bộ; thư mục OneDrive; ổ USB exFAT; đường dẫn Unicode/dài.

### 3.2 Phân bổ (không cần chạy full tích Descartes)

Ký hiệu: F = full suite, S = smoke (khởi động, unlock, import/xem 1 file, lock), – = bỏ qua.

| Khu vực | W11 x64 100% | W11 x64 150% + 2 màn | W11 x64 200% | W10 22H2 | W11 ARM64 | Standard user | Admin elevated |
|---------|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Bảo mật (§4) | F | F | S | F | S | F | S |
| Unlock/onboarding (§5.1–5.2) | F | S | S | F | S | F | S |
| Shell: tray, auto-lock, cửa sổ (§5.3) | F | F | F | F | S | S | S |
| Import/Export/Drag-drop (§5.4) | F | S | S | F | S | F | S (UIPI) |
| Viewer/Media 16 định dạng (§6) | F | S | S | F | F | S | – |
| Notes/Trash/Folders (§5.5) | F | – | – | S | – | – | – |
| Backup/Restore/Import CalcSafe (§5.6) | F | – | – | F | S | S | – |
| Settings/theme/phím tắt (§5.7) | F | F | F | S | S | – | – |
| Hiệu năng (§7) | F | – | – | F | F | – | – |

---

## 4. Test case bảo mật (ưu tiên 1)

Mỗi case ghi: **ID | Bước | Kỳ vọng | Kết quả (Pass/Fail/Note)**.

### 4.1 Chống chụp/quay màn hình (`setContentProtection`)

Điều kiện: Settings bật *Screen-capture protection*, vault **đang mở khoá**. Theo code, chỉ bật khi `config.contentProtection && session.isUnlocked`.

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-CAP-01 | Win+Shift+S (Snipping Tool) chụp toàn màn hình | Vùng cửa sổ app bị **loại khỏi ảnh** (thấy desktop phía sau) trên W10 2004+ và W11. Nếu fallback `WDA_MONITOR` thì ra màu đen |
| SEC-CAP-02 | PrintScreen, dán vào Paint | Như trên |
| SEC-CAP-03 | Snipping Tool chế độ **quay video** (W11) | Không thấy nội dung app |
| SEC-CAP-04 | OBS Studio: *Display Capture* và *Window Capture (WGC + BitBlt)* | Display: vùng app trống hoặc đen. Window Capture: đen hoặc trống |
| SEC-CAP-05 | Microsoft Teams, Zoom, Google Meet (trình duyệt) chia sẻ **toàn màn hình** và chia sẻ **cửa sổ** | Người xem không thấy nội dung vault |
| SEC-CAP-06 | Xbox Game Bar (Win+G) quay | Không thấy nội dung |
| SEC-CAP-07 | Phát video trong viewer (texture libmpv) rồi chụp | Video **cũng** bị loại. Đây là case dễ fail nhất vì có thể libmpv render qua surface riêng |
| SEC-CAP-08 | Khoá vault (màn calculator hoặc password) rồi chụp | Protection **tắt** khi khoá (theo code), nên màn calculator chụp được. Xác nhận đúng ý đồ, ghi vào release notes |
| SEC-CAP-09 | Tắt rồi bật lại option khi đang mở | Có hiệu lực ngay, không cần restart |
| SEC-CAP-10 | Remote Desktop (mstsc) vào máy đang mở app | Ghi lại hành vi (thường hiện đen). Chỉ để tham khảo |
| SEC-CAP-11 | Kéo cửa sổ sang màn 2 rồi chụp | Vẫn được bảo vệ |

> Kỳ vọng phải nói rõ với người dùng: chống capture **không** chống được máy ảnh, capture card hay phần mềm cấp driver. Ghi vào FAQ.

### 4.2 Khoá khi Win+L, sleep, idle

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-LOCK-01 | Vault mở, nhấn **Win+L**, đăng nhập lại | Vault đã khoá (`LockReason.systemLock`), cửa sổ ở màn unlock/calculator |
| SEC-LOCK-02 | Ctrl+Alt+Del → Lock | Như trên |
| SEC-LOCK-03 | Start → Sleep (máy S3), wake | Đã khoá (event `sleep`) |
| SEC-LOCK-04 | Máy **Modern Standby**: gập nắp, chờ 2 phút, mở | Đã khoá. Nếu `PBT_APMSUSPEND` không tới thì clock-jump detection phải bắt được. Ghi lại cơ chế nào kích hoạt (`PV_MEDIA_LOG`/debug log) |
| SEC-LOCK-05 | Hibernate rồi resume | Đã khoá |
| SEC-LOCK-06 | Fast User Switching sang user khác rồi quay lại | Đã khoá (WTS_SESSION_LOCK) |
| SEC-LOCK-07 | Idle auto-lock = 1 phút, không động chuột/phím | Khoá đúng hạn ±5 s |
| SEC-LOCK-08 | Lock on minimize bật, nhấn minimize | Khoá ngay |
| SEC-LOCK-09 | Đang phát video thì Win+L | Video dừng, media server huỷ token, URL cũ trả 403/404 |
| SEC-LOCK-10 | Khoá khi đang import 1 GB | Import dừng an toàn hoặc hoàn tất trước khi khoá; index không hỏng; mở lại thấy trạng thái nhất quán |

### 4.3 File plaintext tạm và dọn dẹp

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-TMP-01 | "Open with external app" một PDF, rồi khoá vault | `%TEMP%\privacy_vault_plain` bị xoá. File được ghi đè trước khi xoá (`overwriteAndDelete`) |
| SEC-TMP-02 | Như trên nhưng app ngoài (Acrobat, Word) **vẫn giữ file** khi khoá | Windows không cho xoá file đang mở. Ghi lại hành vi: lỗi được nuốt, file **còn sót**. Lần khởi động sau `PlainTemp.wipe()` phải xoá được. Cân nhắc cảnh báo người dùng |
| SEC-TMP-03 | Kill app qua Task Manager khi còn file tạm, rồi mở lại | Lúc khởi động thư mục tạm bị xoá sạch |
| SEC-TMP-04 | Tìm plaintext rò ở chỗ khác: `%TEMP%`, `%LOCALAPPDATA%\Temp`, thư mục vault, thumbnail cache Explorer | Không có file giải mã nào ngoài `privacy_vault_plain`. Viewer ảnh/video **không** ghi file tạm (stream qua loopback) |
| SEC-TMP-05 | Kiểm tra Recent Files hoặc Jump List của Windows sau khi mở file ngoài | Ghi nhận rò rỉ tên file qua Recent của app ngoài. Đây là giới hạn, ghi vào FAQ |
| SEC-TMP-06 | Defender quét file tạm trong lúc mở | Không làm hỏng luồng mở hay xoá |

### 4.4 Credential Manager, secure storage, vị trí dữ liệu

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-CRED-01 | Bật Windows Hello unlock | Prompt Hello hiện, enroll thành công. Kiểm tra `Control Panel → Credential Manager → Windows Credentials` và thư mục app support (`*.secure`). Ghi lại cơ chế thực tế của bản 4.2.2 (key trong Credential Manager + file AES-GCM, theo mô tả package) |
| SEC-CRED-02 | Unlock bằng Hello: nhận vân tay hoặc mặt; huỷ prompt; sai 5 lần | Thành công thì mở; huỷ thì về màn cũ, không crash; fallback password vẫn dùng được |
| SEC-CRED-03 | Đổi password vault | Hello vẫn dùng được (device slot độc lập) |
| SEC-CRED-04 | Tắt Hello trong Settings app | Entry Credential Manager và file `.secure` bị xoá; slot device bị gỡ khỏi header |
| SEC-CRED-05 | User B đăng nhập cùng máy, mở cùng thư mục vault | User B không unlock được bằng Hello của A (credential gắn theo user) |
| SEC-CRED-06 | Gỡ vân tay hoặc reset PIN Windows Hello | App xử lý được; fallback password |
| SEC-CRED-07 | Máy không có Hello (VM) | Option bị ẩn hoặc disabled |
| SEC-DATA-01 | Kiểm tra `%APPDATA%\com.privacyvault\privacy_vault\config.json` | Không chứa bí mật (PIN, password, key); chỉ preference và đường dẫn |
| SEC-DATA-02 | Domain có roaming profile | Ghi nhận rủi ro sync vault lớn. **Đề xuất** đổi default sang `%LOCALAPPDATA%` (cần dev quyết) |

### 4.5 Khoá file, đường dẫn đặc biệt, OneDrive

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-FS-01 | Tạo vault ở `C:\Users\<tên>\Tài liệu\Kho bí mật đặc biệt\` (tiếng Việt có dấu, NFC) | Tạo, mở, import, export bình thường |
| SEC-FS-02 | Import file tên `Ảnh_gia_đình_😀_日本.jpg` | Tên hiển thị đúng, export ra đúng tên |
| SEC-FS-03 | Đường dẫn > 260 ký tự (thư mục lồng sâu), làm cả vault ở đó và file import từ đó | Đọc ghi OK, hoặc báo lỗi rõ ràng; không crash, không mất dữ liệu. Ghi lại có phụ thuộc `LongPathsEnabled` không |
| SEC-FS-04 | Vault trên ổ USB exFAT, rút USB khi đang mở | App báo lỗi, tự khoá; cắm lại mở bình thường; index không hỏng (atomic write) |
| SEC-FS-05 | Vault trong thư mục **OneDrive** đang sync, import 50 file | Không lỗi sharing violation. Nếu có thì retry. Không sinh file "conflict copy" làm hỏng index |
| SEC-FS-06 | OneDrive Files On-Demand: vault chỉ "online-only" | Mở vault kích hoạt tải về; app không treo vô hạn |
| SEC-FS-07 | Mở cùng vault ở 2 instance app hoặc 2 máy qua OneDrive | Có cơ chế chặn (single instance hoặc lock file), nếu không thì ghi là known issue |
| SEC-FS-08 | Import kèm "Delete originals" | File gốc bị ghi đè rồi xoá; **không** vào Recycle Bin. Với file trên OneDrive: bản trên cloud **vẫn còn trong lịch sử OneDrive**. Cảnh báo này phải có trong UI hoặc FAQ |
| SEC-FS-09 | Delete originals với file read-only hoặc đang bị app khác mở | Báo lỗi từng file, phần còn lại vẫn import xong |
| SEC-FS-10 | Đường dẫn UNC `\\server\share\vault` | Hoạt động hoặc báo không hỗ trợ |

### 4.6 Mạng: loopback server, Firewall, Defender, SmartScreen

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-NET-01 | Lần đầu phát video | Server bind `127.0.0.1:<random>`. **Không** có hộp thoại Windows Defender Firewall (bind loopback không cần rule inbound). Nếu có prompt thì là bug: kiểm tra có bind `0.0.0.0` không |
| SEC-NET-02 | `netstat -ano | findstr <PID>` | Chỉ LISTENING trên `127.0.0.1`, không có `0.0.0.0` hay `[::]` |
| SEC-NET-03 | Từ máy khác trong LAN truy cập port | Không kết nối được |
| SEC-NET-04 | Trên cùng máy, `curl http://127.0.0.1:<port>/` không có token hoặc sai token | 403/404, không lộ nội dung, không liệt kê |
| SEC-NET-05 | Khoá vault rồi dùng lại URL có token cũ | Bị từ chối |
| SEC-NET-06 | Bật bên thứ ba AV (Kaspersky, ESET, Bitdefender, nếu có) | Video phát được; ghi lại AV nào chặn loopback |
| SEC-NET-07 | Wireshark hoặc Resource Monitor: app có kết nối ra Internet không | **Không có** kết nối outbound nào, kể cả font (Lato đã bundle) |
| SEC-NET-08 | Tải bản build **chưa ký** về VM sạch qua trình duyệt rồi chạy | SmartScreen "Windows protected your PC". Ghi lại đầy đủ để làm tài liệu, và xác nhận cần ký code (xem `publishing-guide.md`) |
| SEC-NET-09 | Defender full scan thư mục cài và thư mục vault | Không bị gắn cờ malware. Nếu bị false positive thì gửi mẫu cho Microsoft |
| SEC-NET-10 | Smart App Control (W11 bật) chạy exe chưa ký | Ghi lại: SAC có thể **chặn hẳn** exe chưa ký |

### 4.7 Clipboard

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-CLIP-01 | Copy recovery code hoặc nội dung note, chờ hết thời gian clear | Clipboard bị xoá nếu vẫn còn nội dung của app |
| SEC-CLIP-02 | Copy, rồi copy thứ khác ngoài app trước khi hết hạn | Không xoá nội dung người dùng copy sau |
| SEC-CLIP-03 | Bật **Clipboard history** (Win+V) và Cloud clipboard | Ghi nhận: nội dung **vẫn nằm trong lịch sử Win+V** và có thể sync cloud. Cân nhắc đánh dấu `ExcludeClipboardContentFromMonitorProcessing` / `CanIncludeInClipboardHistory=0` (cần code native; đề xuất cho dev) |
| SEC-CLIP-04 | Khoá vault khi clipboard còn nội dung của app | Bị xoá ngay |

### 4.8 Panic hotkey

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SEC-HK-01 | App ở background hoặc minimize, nhấn **Ctrl+Shift+L** | Khoá ngay và ẩn cửa sổ |
| SEC-HK-02 | App khác đã chiếm Ctrl+Shift+L (ví dụ một số IDE hoặc phần mềm gõ) | Đăng ký fail. **Hiện chỉ có `debugPrint`, người dùng không biết.** Ghi known issue; đề xuất hiển thị cảnh báo trong Settings |
| SEC-HK-03 | Bộ gõ tiếng Việt (UniKey, EVKey, bộ gõ Windows) đang bật | Hotkey vẫn hoạt động |
| SEC-HK-04 | Tắt option panic hotkey | Hotkey được giải phóng (app khác dùng được) |
| SEC-HK-05 | Trong app (focus) nhấn Ctrl+L | Khoá (shortcut nội bộ trong `app.dart`) |

---

## 5. Test case chức năng

### 5.1 Onboarding

| ID | Bước | Kỳ vọng |
|----|------|---------|
| ONB-01 | Lần đầu chạy, tạo vault mặc định | Vault tạo ở `%APPDATA%\com.privacyvault\privacy_vault\Vaults\Personal` |
| ONB-02 | Tạo vault ở thư mục tự chọn (Unicode) | OK, lần sau tự mở đúng vault |
| ONB-03 | Hiển thị recovery code | Có nút copy (clipboard guard), yêu cầu xác nhận đã lưu |
| ONB-04 | Open existing folder: chọn vault tạo từ **macOS** (copy qua USB) | Mở được; đây là case tương thích chéo quan trọng (endianness, path separator, NFC/NFD tên file) |
| ONB-05 | Restore `.pvbackup` tạo trên macOS | Khôi phục vào `Vaults\Restored <stamp>`, nội dung đầy đủ |
| ONB-06 | Chọn thư mục không phải vault hoặc vault hỏng | Báo lỗi rõ ràng |

### 5.2 Phương thức mở khoá

| ID | Bước | Kỳ vọng |
|----|------|---------|
| UNL-01 | Calculator disguise: nhập PIN rồi `=` | Mở vault |
| UNL-02 | Nhập PIN rồi **giữ** `=` | Mở vault (theo cấu hình) |
| UNL-03 | Phép tính bình thường (12+3=) | Ra kết quả đúng, không lộ gì |
| UNL-04 | **Nhấn giữ CLR** | Chuyển sang màn password |
| UNL-05 | Bàn phím vật lý: số, Enter/numpad Enter, Backspace, Esc/Delete | Hoạt động như calculator thật |
| UNL-06 | Calculator mode khi khoá: cửa sổ thu nhỏ, title "Calculator", taskbar hiện "Calculator" | Đúng. Ghi nhận: **icon trên taskbar và tên trong Task Manager vẫn là `privacy_vault.exe`**, có thể lộ |
| UNL-07 | Password đúng, sai, sai nhiều lần | Đúng thì mở; sai thì báo lỗi; có delay hoặc giới hạn nếu thiết kế có |
| UNL-08 | Windows Hello | Xem SEC-CRED-02 |
| UNL-09 | **Decoy vault**: nhập PIN hoặc password decoy | Mở vault giả, không có dấu hiệu vault thật |
| UNL-10 | Recovery code: quên password, nhập recovery code, đặt password mới | Dữ liệu còn nguyên |

### 5.3 Shell: cửa sổ, tray, đóng

| ID | Bước | Kỳ vọng |
|----|------|---------|
| SH-01 | Close action = "lock & hide to tray", bấm X | Khoá vault, cửa sổ ẩn, tray icon còn |
| SH-02 | Click trái tray icon | Hiện cửa sổ (màn khoá) |
| SH-03 | Click phải tray icon | Menu: Show / Lock now (Ctrl+Shift+L) / Quit. "Lock now" disabled khi đã khoá |
| SH-04 | Close action = Quit, bấm X | Khoá, dọn temp, thoát hẳn (không còn process trong Task Manager) |
| SH-05 | **Calculator mode** bấm X | Thoát hẳn, **không** có tray icon |
| SH-06 | Tray icon ở 100/150/200% DPI, theme sáng/tối của taskbar | Icon nét, không mờ (ICO đủ size) |
| SH-07 | Tray icon bị Windows 11 gom vào overflow (^) | Vẫn mở được từ overflow |
| SH-08 | Alt+F4 | Giống bấm X |
| SH-09 | Đăng xuất hoặc shutdown Windows khi app đang chạy | App thoát sạch (WM_QUERYENDSESSION/ENDSESSION), temp được dọn, không chặn shutdown |
| SH-10 | Kéo cửa sổ giữa 2 màn khác DPI | Layout scale đúng, không nhoè |
| SH-11 | Snap layouts (Win+Z, Win+mũi tên) | Hoạt động |
| SH-12 | Mở lần 2 khi đang chạy (double-click exe) | Ghi lại hành vi. Đề xuất single-instance: focus cửa sổ cũ |

### 5.4 Import / Export

| ID | Bước | Kỳ vọng |
|----|------|---------|
| IO-01 | Import file (multi-select) | OK, có tiến trình |
| IO-02 | Import thư mục (giữ cấu trúc nếu có) | OK |
| IO-03 | **Drag-drop** từ Explorer (file + thư mục) | OK |
| IO-04 | Drag-drop khi app chạy **elevated** còn Explorer thường | Không drop được (UIPI). Ghi known issue, khuyên không chạy admin |
| IO-05 | Import file 4 GB+ | Thành công, RAM không tăng tuyến tính (chunked) |
| IO-06 | Import với Delete originals | Xem SEC-FS-08 |
| IO-07 | Export 1 file và nhiều file ra thư mục | Nội dung khớp (so SHA-256 với gốc: `Get-FileHash`) |
| IO-08 | Export trùng tên | Đổi tên hoặc hỏi ghi đè |
| IO-09 | Ctrl+O | Mở hộp thoại import (hoặc open) đúng chức năng |

### 5.5 Notes, Trash, Folders

| ID | Bước | Kỳ vọng |
|----|------|---------|
| NT-01 | Tạo, sửa, xoá note với tiếng Việt (gõ Telex qua UniKey và bộ gõ Windows) | Không mất ký tự, không lặp dấu (lỗi IME hay gặp trên Flutter Windows) |
| NT-02 | Ctrl+F tìm kiếm | Tìm được tên file hoặc note có dấu và không dấu (ghi lại hành vi) |
| TR-01 | Xoá file (Delete), xem Trash, restore | OK |
| TR-02 | Retention: đặt 1 ngày, chỉnh đồng hồ +2 ngày | Item hết hạn bị xoá vĩnh viễn |
| FD-01 | Tạo, đổi tên, di chuyển, xoá folder; Ctrl+A rồi Delete | OK |

### 5.6 Backup, Restore, Integrity, CalcSafe

| ID | Bước | Kỳ vọng |
|----|------|---------|
| BK-01 | Tạo backup `.pvbackup` ra ổ khác | OK |
| BK-02 | Verify integrity vault nguyên vẹn | Báo OK |
| BK-03 | Sửa 1 byte trong một blob rồi verify | Phát hiện đúng file hỏng (AEAD tag) |
| BK-04 | Restore backup Windows trên macOS và ngược lại | OK |
| BK-05 | Import từ thư mục CalcSafe mobile (`.vault_data` copy từ Android) | Dữ liệu chuyển đúng; tên file Unicode đúng |

### 5.7 Settings, theme, phím tắt

| ID | Bước | Kỳ vọng |
|----|------|---------|
| ST-01 | Ctrl+, mở Settings | OK |
| ST-02 | Đổi theme và calculator style | Áp dụng ngay, lưu sau restart |
| ST-03 | Ctrl+A, Delete (và Ctrl+Backspace), Ctrl+F, Ctrl+O, Enter, Esc, mũi tên trong viewer | Đúng chức năng |
| ST-04 | Font Lato hiển thị tiếng Việt (ạ, ặ, ề, ỡ...) | Không vỡ dấu; nếu Lato thiếu glyph thì fallback hợp lý |

---

## 6. Phát media (16 định dạng, đối chiếu với macOS)

Dùng **cùng bộ 16 file mẫu đã verify trên macOS**, kể cả MOV interleave kém. Copy thư mục mẫu sang `C:\pvclips\`.

| # | Định dạng (container / codec) | Phát | Seek | Âm thanh | Ghi chú |
|---|-------------------------------|:-:|:-:|:-:|---------|
| 1 | MP4 / H.264 + AAC | | | | |
| 2 | MP4 / HEVC (H.265) | | | | HW decode qua D3D11VA |
| 3 | M4V | | | | |
| 4 | MOV / H.264 hoặc HEVC (iPhone, có HDR) | | | | Tone-mapping HDR |
| 5 | MOV interleave kém (moov cuối, chunk lệch) | | | | Case khó nhất: theo dõi số range request qua loopback (`PV_MEDIA_LOG=1`) |
| 6 | MKV / H.264 hoặc VP9 + Opus | | | | |
| 7 | WebM / VP9 hoặc AV1 | | | | AV1 decode CPU nặng trên máy yếu |
| 8 | AVI / MPEG-4 Part 2 | | | | |
| 9 | WMV / WMV9 + WMA | | | | Định dạng "nhà" của Windows, người dùng hay có |
| 10 | FLV | | | | |
| 11 | 3GP | | | | |
| 12 | MPG / MPEG-2 | | | | |
| 13 | TS / M2TS / MTS (AVCHD) | | | | |
| 14 | OGV / Theora | | | | |
| 15 | MP3, M4A/AAC, WAV | | | | |
| 16 | FLAC, OGG/Opus | | | | |

Các extension trên lấy từ bảng MIME trong `lib/services/media_server.dart` (`_mime`) và `vault_core` (`_extKinds`). Repo không ghi danh sách 16 file đã verify trên macOS, nên cần lấy đúng bộ file mẫu đó.

> Nếu danh sách 16 định dạng của macOS khác bảng trên thì **lấy danh sách macOS làm chuẩn** và sửa lại bảng này.

Case bổ sung:
- MED-01: Phát rồi seek liên tục 20 lần: không treo, không rò RAM.
- MED-02: Chuyển nhanh giữa 10 video bằng mũi tên: server không rò kết nối (kiểm tra `netstat`).
- MED-03: Ảnh: JPEG, PNG, HEIC (có thể không hỗ trợ, ghi lại), WebP, GIF động, ảnh 50 MP.
- MED-04: Text: UTF-8 tiếng Việt, UTF-16 có BOM, file 10 MB.
- MED-05: Fullscreen video trên màn 2; thoát fullscreen bằng Esc.
- MED-06: Self-test tự động (xem §8: phải dùng thư mục, **không** dùng danh sách file):
  ```powershell
  $env:PV_SELFTEST_CLIPS = "C:\pvclips"
  $env:PV_SELFTEST_PLAY  = "1"
  $env:PV_MEDIA_LOG      = "1"
  flutter run -d windows        # chỉ chạy ở debug (kDebugMode)
  ```

---

## 7. Mục tiêu hiệu năng

Đo trên máy W11 tầm trung (Core i5 thế hệ 11 hoặc Ryzen 5 5600U, 16 GB RAM, NVMe) và ghi số cho W10 và ARM64.

| Chỉ số | Mục tiêu | Cách đo |
|--------|----------|---------|
| Khởi động lạnh đến màn khoá | ≤ 2 s | Đồng hồ hoặc log timestamp |
| Unlock (Argon2id) | 0,5–2 s; UI không đơ (chạy isolate) | Đồng hồ |
| Import 1 GB (1 file) | ≥ 80 MB/s trên NVMe (ChaCha20-Poly1305 Dart thuần, nên chậm hơn native; ghi số thực tế) | Đồng hồ |
| Import 1 000 ảnh nhỏ | ≤ 60 s | |
| Mở thư mục 5 000 item | Cuộn mượt ≥ 50 fps | Flutter DevTools (profile build) |
| Thời gian đến khung hình đầu của video 1080p | ≤ 1,5 s | |
| Video 4K H.264/HEVC | Không giật, CPU < 50% khi HW decode | Task Manager |
| RAM idle (unlocked, 5 000 item) | ≤ 400 MB | Task Manager (Private working set) |
| RAM khi import 4 GB | Không tăng quá ~200 MB so với idle | |
| Khoá đến khi dọn xong temp | ≤ 1 s | |

---

## 8. Known issues cần xác minh

| ID | Vấn đề | Chi tiết | Đề xuất |
|----|--------|----------|---------|
| KI-01 | **`PV_SELFTEST_CLIPS` tách bằng `':'`** | `lib/main.dart`: `selfTest.split(':')`. Trên Windows, `C:\a.mp4:C:\b.mp4` bị tách thành `C`, `\a.mp4`, `C`, `\b.mp4`; ngay cả một file `C:\a.mp4` cũng hỏng | Tạm thời chỉ truyền **thư mục**. Sửa code: dùng `Platform.isWindows ? ';' : ':'` (giống `PATH`) |
| KI-02 | Hotkey trùng thì fail không báo | `_registerHotkey` chỉ `debugPrint` | Hiển thị trạng thái hotkey trong Settings |
| KI-03 | Tray icon `.ico` | Cần đủ size 16/20/24/32/40/48 cho các mức DPI | Kiểm tra bằng SH-06; tạo lại ICO nếu mờ |
| KI-04 | Vault mặc định nằm trong Roaming AppData | Roaming profile và MSIX virtualization (bị xoá khi uninstall) | Cân nhắc `%LOCALAPPDATA%` hoặc `Documents\Privacy Vault`; với bản MSIX thì **bắt buộc** xử lý |
| KI-05 | `PBT_APMSUSPEND` không có trên Modern Standby | | Dựa vào clock-jump và session lock; có thể đăng ký `RegisterSuspendResumeNotification` |
| KI-06 | Windows Clipboard History giữ nội dung copy | SEC-CLIP-03 | Native: set format `ExcludeClipboardContentFromMonitorProcessing` |
| KI-07 | Calculator disguise lộ qua tên process hoặc icon taskbar | UNL-06 | Ghi FAQ; có thể đổi icon taskbar lúc runtime (`WM_SETICON`) |
| KI-08 | File tạm bị app ngoài khoá thì không xoá được khi lock | SEC-TMP-02 | Retry lúc khởi động (đã có), thêm cảnh báo |
| KI-09 | Message của `HandleTopLevelWindowProc` có thể nuốt event power hoặc session | §2.3 | Test SEC-LOCK-01/03 |
| KI-10 | ARM64 media_kit | §1.2 | |

---

## 9. Thu thập log

```powershell
# Chạy debug, lưu toàn bộ stdout (debugPrint)
$env:PV_MEDIA_LOG = "1"
flutter run -d windows -v 2>&1 | Tee-Object -FilePath "$env:USERPROFILE\Desktop\pv_run.log"

# Bản release: debugPrint không ra console. Chạy từ terminal để xem stderr nếu có
.\build\windows\x64\runner\Release\privacy_vault.exe

# Crash native: bật LocalDumps cho exe (cần admin)
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\privacy_vault.exe" -Force
New-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\privacy_vault.exe" -Name DumpType -Value 2 -PropertyType DWORD -Force
# Dump nằm ở %LOCALAPPDATA%\CrashDumps

# Event Viewer: Windows Logs → Application (nguồn "Application Error", ".NET Runtime", "Windows Error Reporting")
Get-WinEvent -LogName Application -MaxEvents 50 | Where-Object { $_.Message -match 'privacy_vault' }

# Kiểm tra socket
netstat -ano | findstr LISTENING | findstr <PID>

# Kiểm tra file tạm
Get-ChildItem "$env:TEMP\privacy_vault_plain" -Recurse -Force -ErrorAction SilentlyContinue
```

- Công cụ phụ: **Process Monitor** (Sysinternals) lọc theo `privacy_vault.exe` để bắt file plaintext rò và lỗi sharing violation; **Process Explorer** để xem handle đang mở.
- Bug report gồm: build (commit), OS build (`winver`), DPI, user type, vị trí vault (NTFS/OneDrive/USB), log, dump, các bước tái hiện. **Không** đính kèm dữ liệu vault thật hoặc password.

---

## 10. Gợi ý CI

GitHub Actions (`windows-latest` đã có VS 2022) hoặc GitLab SaaS Windows runner (`saas-windows-medium-amd64`):

```yaml
# .github/workflows/windows.yml (rút gọn)
jobs:
  build-windows:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: '3.44.x', channel: stable, cache: true }
      - run: flutter pub get
        working-directory: apps/privacy_vault
      - run: flutter analyze lib test
        working-directory: apps/privacy_vault
      - run: flutter test
        working-directory: apps/privacy_vault
      - run: dart test
        working-directory: packages/vault_core
      - run: flutter build windows --release
        working-directory: apps/privacy_vault
      - uses: actions/upload-artifact@v4
        with:
          name: privacy_vault-windows-x64
          path: apps/privacy_vault/build/windows/x64/runner/Release/
```

- Cache: Pub cache và thư mục tải libmpv của media_kit (giảm lỗi mạng R2).
- GitLab: runner Windows SaaS dùng shell PowerShell; cài Flutter bằng `git clone -b stable` hoặc `choco install flutter`. Thời gian khởi động runner lâu hơn Linux.
- Bước ký code và đóng gói MSIX: xem `publishing-guide.md`. Secrets (chứng chỉ, Azure credentials) để trong **CI variables (masked/protected)**, không commit.
- Smoke test UI tự động: `flutter test integration_test -d windows` (cần thêm integration test sau). Capture protection, Hello, tray và Win+L **phải test tay**.

---

## 11. Checklist hoàn tất (exit criteria)

**Build**
- [ ] `flutter build windows --release` thành công trên máy sạch và trên CI
- [ ] Bản Release chạy trên VM sạch W10 22H2 và W11 (không cài VS), không thiếu DLL
- [ ] ARM64: đã xác định native hay emulated

**Bảo mật (100% Pass, không có ngoại lệ chưa ký duyệt)**
- [ ] SEC-CAP-01…07, 11 Pass trên W10 và W11 (Snipping Tool, OBS, Teams/Zoom)
- [ ] SEC-LOCK-01…09 Pass (Win+L, sleep S3 và Modern Standby, idle, minimize)
- [ ] SEC-TMP-01, 03, 04 Pass; SEC-TMP-02 có phương án
- [ ] SEC-NET-01…05, 07 Pass (chỉ loopback, không có outbound, không có firewall prompt)
- [ ] SEC-CRED-01…05 Pass
- [ ] SEC-FS-01…05, 08 Pass (Unicode, long path, OneDrive, delete originals)

**Chức năng**
- [ ] Toàn bộ §5 Pass trên W11 x64; smoke Pass trên W10 và ARM64
- [ ] 16/16 định dạng media phát và seek được (hoặc khác biệt so với macOS đã ghi lại)
- [ ] Vault tạo trên macOS mở được trên Windows và ngược lại; `.pvbackup` dùng chéo được

**Chất lượng**
- [ ] Mục tiêu hiệu năng §7 đạt hoặc có số đo và chấp nhận
- [ ] Hiển thị đúng ở 100/150/200% và multi-monitor
- [ ] Không có crash trong 2 giờ dùng liên tục (soak test)
- [ ] Known issues §8 đã phân loại: sửa trước release, hoặc ghi release notes/FAQ
- [ ] Đã ký code exe/MSIX; SmartScreen không chặn (xem `publishing-guide.md`)
