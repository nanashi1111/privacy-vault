# Privacy Vault: hướng dẫn phát hành (Windows, macOS, Linux)

> Cập nhật: 11/2026. Phí, chính sách và yêu cầu của các store thay đổi thường xuyên. Mỗi dữ kiện quan trọng đều có link nguồn ngay cạnh.
> Ký hiệu: **[Đã xác minh]** là đã đối chiếu nguồn chính thức trong lúc viết. **[Chưa xác minh]** là chưa tìm được nguồn chính thức hiện hành hoặc các nguồn mâu thuẫn nhau; phải kiểm tra lại trước khi làm.
> App: Flutter 3.44, bundle id `com.privacyvault.privacyVault`, mã hoá cục bộ (Argon2id, ChaCha20-Poly1305 thuần Dart), không có network ngoài loopback `127.0.0.1`.

---

## 0. Tóm tắt điều hành

| Kênh | Công sức | Chặn hiện tại | Ưu tiên |
|------|----------|---------------|---------|
| Website: DMG notarized + EXE/MSI đã ký | Thấp đến vừa | Cần Apple Developer ID và chứng chỉ ký Windows | **1** |
| winget | Thấp | Cần installer đã ký (khuyến nghị) và URL ổn định | **1** |
| Microsoft Store (MSIX) | Vừa | Vault mặc định trong AppData bị ảo hoá và **xoá khi gỡ app**; cần xác minh loopback trong MSIX | **2** |
| Homebrew Cask | Thấp | Bắt buộc signed + notarized; có tiêu chí "notability" | 2 |
| Mac App Store | **Cao** | App Sandbox đang **tắt**; cần security-scoped bookmark; rủi ro review với tính năng ngụy trang calculator (2.3.1, 2.5.19) | 3 |
| Flathub / Snap Store | Vừa | Domain của app ID (Flathub), portal, libsecret | 3 |
| AppImage, .deb/.rpm | Thấp | | 3 |
| Chocolatey, Scoop, Setapp | Thấp đến vừa | | 4 (tuỳ chọn) |

---

## 1. Microsoft Store

### 1.1 Tài khoản Partner Center

| Loại | Phí | Ghi chú |
|------|-----|---------|
| Individual | **Miễn phí** (trước đây 19 USD); không cần thẻ tín dụng, xác minh bằng giấy tờ tùy thân | **[Đã xác minh]** Microsoft công bố toàn cầu ngày 10/09/2025: https://blogs.windows.com/windowsdeveloper/2025/09/10/free-developer-registration-for-individual-developers-on-microsoft-store/ |
| Company | **99 USD một lần** | Cần xác minh doanh nghiệp (vài ngày đến vài tuần). Tên publisher hiển thị là tên công ty. Theo cùng nguồn, cùng thời điểm |

- Hoa hồng: 15% cho app (12% cho game) nếu dùng commerce của Store. App không phải game có thể dùng hệ thống thanh toán riêng và giữ 100% (chính sách từ 2021). **[Chưa xác minh lại trong năm 2026]**
- Khuyến nghị: với app bảo mật, nên dùng **tài khoản Company** để tên publisher đáng tin hơn. Tên này cũng phải khớp `Publisher CN` của chứng chỉ ký nếu tự ký bản ngoài Store.

### 1.2 Chọn hình thức gói

| | MSIX (khuyến nghị cho Store) | MSI/EXE (Win32 submission) |
|---|---|---|
| Ký code | **Store ký lại** MSIX, không cần chứng chỉ riêng | Installer và các file PE **phải ký** bằng chứng chỉ chain tới Microsoft Trusted Root; tự ký không được chấp nhận |
| Hosting | Upload lên Partner Center | Bạn tự host installer qua URL HTTPS có version, nội dung tại URL không được đổi |
| Cập nhật | Store tự cập nhật | App tự cập nhật hoặc qua Store khi gửi bản mới |
| Yêu cầu | Package identity, capabilities | Installer phải hỗ trợ **silent install**, offline |
| Nguồn | https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msix/create-app-submission | https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/create-app-submission **[Đã xác minh: trang tồn tại; chi tiết silent-install lấy từ tài liệu cũ hơn]** |

Với app này, **MSIX là lựa chọn rẻ nhất** vì không cần mua chứng chỉ. Bản website vẫn cần chứng chỉ (§1.6).

### 1.3 Đóng gói MSIX bằng package `msix`

```yaml
# pubspec.yaml (dev_dependencies: msix: ^3.18.0)
msix_config:
  display_name: Privacy Vault
  publisher_display_name: <Tên publisher đúng như Partner Center>
  identity_name: <Package/Identity/Name từ Partner Center>          # vd: 12345YourCompany.PrivacyVault
  publisher: CN=<GUID từ Partner Center>                             # Package/Identity/Publisher
  msix_version: 1.0.0.0                                              # số thứ 4 phải là 0 cho Store
  logo_path: assets/icon/app_icon_1024.png
  languages: en-us, vi-vn
  capabilities: internetClient, privateNetworkClientServer          # xem §1.4
  store: true                                                        # bỏ qua ký khi build cho Store
  # app_installer / certificate_path: chỉ dùng khi sideload
```

```powershell
flutter build windows --release
dart run msix:create --store          # tạo build\windows\x64\runner\Release\privacy_vault.msix
```

- Package: https://pub.dev/packages/msix (bản 3.x). Trong các phiên bản cũ `--store` là cờ dòng lệnh; xem lại docs 3.18 để biết `store: true` có dùng trong `msix_config` được không. **[Chưa xác minh tên khóa chính xác ở 3.18]**
- `identity_name`, `publisher` và `publisher_display_name` lấy từ **Partner Center → Product → Product identity** sau khi reserve tên.
- Kiểm tra cục bộ: sideload bằng chứng chỉ test (`dart run msix:create` không có `--store`) rồi chạy **Windows App Certification Kit** (`appcert.exe`) trước khi submit.

### 1.4 Capabilities và loopback

- Flutter Win32 trong MSIX chạy **full trust** (`runFullTrust`), tức không chạy trong AppContainer. Theo Microsoft: *"Full trust apps run with the same permissions as a standard desktop app"*: https://learn.microsoft.com/windows/msix/msix-containerization-overview **[Đã xác minh]**
- Trang IPC của Microsoft ghi *"loopback connections for IPC are blocked by default for packaged applications"* và yêu cầu `privateNetworkClientServer` cùng `LoopbackAccessRules` khi **hai package** nói chuyện với nhau: https://learn.microsoft.com/en-us/windows/apps/develop/communication/interprocess-communication (cập nhật 09/2026) **[Đã xác minh nội dung]**
- Trường hợp của app này: server và client (libmpv) **nằm trong cùng một tiến trình full trust**. Không tìm được tài liệu chính thức nói rõ trường hợp cùng tiến trình. **[Chưa xác minh]** Nhận định: rất có thể chạy được, vì network isolation chỉ áp dụng cho AppContainer. Việc cần làm:
  1. Khai báo `privateNetworkClientServer` (vô hại, phòng hờ).
  2. **Bắt buộc test**: cài MSIX đã sideload, phát video qua media server. Nếu không phát được thì xem `CheckNetIsolation LoopbackExempt -s` và log `PV_MEDIA_LOG=1`.
- `runFullTrust` là *restricted capability*. Package `msix` tự thêm nó. Partner Center sẽ yêu cầu giải thích ở mục *Submission options → Restricted capabilities*. Mẫu giải thích:
  > "Privacy Vault is a Win32 desktop application built with Flutter (C++ runner). runFullTrust is required to run the Win32 executable, register a global hotkey, show a tray icon, and use Windows Hello / Credential Manager."

  Nguồn: https://learn.microsoft.com/en-us/windows/uwp/packaging/app-capability-declarations và các thread Microsoft Q&A (thông thường chỉ cần nói "đây là app Win32"). **[Một phần là kinh nghiệm cộng đồng]**

### 1.5 Vấn đề dữ liệu khi chạy MSIX (**chặn**)

- Trong MSIX, các thao tác ghi vào `%APPDATA%` của app bị chuyển hướng sang `%LOCALAPPDATA%\Packages\<PFN>\LocalCache\Roaming\...` và **bị xoá khi gỡ cài đặt**: https://learn.microsoft.com/windows/msix/desktop/desktop-to-uwp-behind-the-scenes **[Đã xác minh nguyên tắc; cần test đường dẫn cụ thể]**
- App đặt vault mặc định ở `getApplicationSupportDirectory()/Vaults/Personal`, tức `%APPDATA%\com.privacyvault\privacy_vault\Vaults\Personal`. **Gỡ app thì mất vault.**
- Trước khi submit MSIX phải làm một trong các việc sau:
  - Đổi vault mặc định sang `Documents\Privacy Vault` (thư mục người dùng, không bị ảo hoá), **hoặc**
  - Bắt buộc người dùng chọn vị trí vault lúc onboarding và cảnh báo rõ ràng.
- Đồng thời: `PlainTemp` dùng `GetTempPath`; trong MSIX đường dẫn này cũng có thể bị chuyển hướng. Cần test việc dọn dẹp.

### 1.6 Ký code cho bản tải trực tiếp (EXE/MSI/MSIX ngoài Store)

| Lựa chọn | Chi phí (tham khảo) | Ghi chú |
|----------|---------------------|---------|
| **Azure Artifact Signing** (tên cũ Trusted Signing) | Theo tháng, 2 tier (5 000 và 100 000 chữ ký/tháng). Bảng giá công khai không hiện số khi đọc tự động. **[Chưa xác minh giá]** | GA từ đầu 2026. Cá nhân **chỉ ở Mỹ và Canada**, tổ chức ở Mỹ, Canada, EU, UK. Có báo cáo onboarding cá nhân bị **tạm dừng** (Q&A 03/2026). **[Nguồn mâu thuẫn]** https://learn.microsoft.com/windows/apps/package-and-deploy/code-signing-options, https://azure.microsoft.com/pricing/details/artifact-signing/ |
| Chứng chỉ OV (Sectigo, DigiCert, SSL.com...) | Khoảng 200–500 USD/năm **[Chưa xác minh]** | Từ 06/2023 private key phải nằm trên HSM/token, nên ký trong CI cần cloud HSM (ví dụ SSL.com eSigner, DigiCert KeyLocker) |
| EV | Đắt hơn | Từ 2024 EV **không còn** tự có reputation SmartScreen ngay; lợi thế so với OV đã giảm **[Chưa xác minh lại]** |

Nếu là doanh nghiệp ở Việt Nam thì Artifact Signing có thể **không dùng được**, vì không thuộc vùng hỗ trợ. Khi đó mua OV kèm cloud HSM.

```powershell
# Ký với signtool (chứng chỉ trên cloud HSM / token)
signtool sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /a build\windows\x64\runner\Release\privacy_vault.exe
# Ký tất cả DLL do mình build (không bắt buộc ký DLL bên thứ ba như libmpv, nhưng nên ký nếu là MSI/EXE gửi Store)
# Artifact Signing: dùng signtool + Azure.CodeSigning.Dlib, hoặc GitHub Action "azure/trusted-signing-action"
```

Installer: dùng **Inno Setup** hoặc **WiX** (MSI). Installer phải hỗ trợ `/VERYSILENT` hoặc `/quiet` (yêu cầu của Store Win32 và winget).

### 1.7 Store listing và chứng nhận

- **Age rating**: trả lời bảng câu hỏi IARC trong Partner Center. Không có nội dung người dùng chia sẻ, không có chat, nên kỳ vọng mức 3+ hoặc Everyone.
- **Privacy policy URL**: Microsoft Store Policy 10.5.1 bắt buộc có khi app truy cập hoặc thu thập thông tin cá nhân. App này xử lý file của người dùng (dù chỉ cục bộ), nên **nên có**. https://learn.microsoft.com/windows/apps/publish/store-policies **[Chưa xác minh số mục hiện hành]**
- **Screenshot**: desktop tối thiểu **1366×768**, hỗ trợ tới 3840×2160, PNG; ít nhất 1, tối đa 10. https://learn.microsoft.com/en-us/windows/uwp/publish/app-screenshots-and-images **[Đã xác minh]**
  - **Không** chụp được cửa sổ app nếu đang bật capture protection. Tắt option này khi chụp screenshot cho store.
- **Logo/Store icon**: 1:1 tối thiểu 300×300 (khuyến nghị 1080×1080 hoặc 2160×2160), có thể thêm poster art 9:16 và box art. **[Chưa xác minh kích thước hiện hành]**
- **Export compliance**: Partner Center không có bảng hỏi kiểu `ITSAppUsesNonExemptEncryption` của Apple; nghĩa vụ tuân thủ luật xuất khẩu Mỹ (EAR) nằm trong App Developer Agreement. **[Chưa xác minh]** Xem §5.3.
- **Lỗi chứng nhận hay gặp**:
  - Thiếu giải thích `runFullTrust`.
  - App crash trên máy sạch (thiếu VC++ runtime hoặc DLL media_kit).
  - Mô tả không nói rõ tính năng ngụy trang calculator. Nên ghi rõ trong *Notes for certification*: PIN mặc định, cách mở (PIN rồi `=`, nhấn giữ CLR) và cung cấp vault demo.
  - Tên "Privacy Vault" có thể đã bị đặt trước. Reserve tên sớm, chuẩn bị tên phụ.

### 1.8 winget

```powershell
winget install wingetcreate
wingetcreate new https://<your-domain>/download/PrivacyVault-1.0.0-x64-setup.exe
winget validate --manifest <thư mục manifest>
winget install --manifest <thư mục manifest>     # test cài
wingetcreate submit <thư mục manifest>           # mở PR vào microsoft/winget-pkgs
# Các bản sau:
wingetcreate update PrivacyVault.PrivacyVault -u <url mới> -v 1.0.1 --submit
```

- PR được validate tự động (schema, quét virus, SmartScreen **URL reputation**) và moderator duyệt. Installer nên tải từ domain của publisher. https://learn.microsoft.com/windows/package-manager/package/repository **[Đã xác minh]**
- Chính sách không bắt buộc ký code, nhưng installer chưa ký dễ bị gắn cờ và người dùng sẽ gặp SmartScreen. **Nên ký.**
- URL phải bất biến theo version, vì hash SHA256 được ghim trong manifest.
- Có thể tự động bằng GitHub Action `vedantmgoyal9/winget-releaser`.

---

## 2. Apple

### 2.0 Chung

- Apple Developer Program: **99 USD/năm** (cá nhân hoặc tổ chức; tổ chức cần D-U-N-S). https://developer.apple.com/programs/ **[Phí ổn định nhiều năm; nên kiểm tra lại]**
- Một tài khoản dùng được cho cả Developer ID (ngoài store) và Mac App Store.

### 2.A Mac App Store

#### 2.A.1 Yêu cầu bắt buộc (Guideline 2.4.5)

Nguyên văn (https://developer.apple.com/app-store/review/guidelines/ **[Đã xác minh 11/2026]**):
- (i) *"They must be appropriately sandboxed"*
- (iv) *"may not download or install standalone apps, kexts, additional code"*
- (vii) *"must use the Mac App Store to distribute updates"*, nên **không dùng Sparkle** ở bản MAS.
- (iii) không tự chạy lúc đăng nhập nếu người dùng chưa đồng ý.

#### 2.A.2 Những gì phải đổi trong app

| Hạng mục | Hiện tại | Phải làm cho MAS |
|----------|----------|------------------|
| App Sandbox | `com.apple.security.app-sandbox = false` (cả 2 file entitlements) | `true` trong entitlements riêng cho MAS (tách config/flavor `mas` khỏi `developer-id`) |
| Truy cập vault ngoài container | Lưu đường dẫn tuyệt đối trong `config.json` | `com.apple.security.files.user-selected.read-write`; khi người dùng chọn thư mục vault (NSOpenPanel, qua `file_selector`) thì tạo **security-scoped bookmark** (`bookmarkData(options: .withSecurityScope)`), lưu bookmark thay cho đường dẫn, mỗi lần mở gọi `startAccessingSecurityScopedResource()`. Cần **plugin native** (Swift MethodChannel); `file_selector` không tự làm bookmark |
| Bookmark entitlement | | `com.apple.security.files.bookmarks.app-scope`. Apple liệt kê entitlement này; một số trả lời DTS nói không cần. **Khai báo cho chắc** |
| Vault mặc định | `~/Library/Application Support/...` | Trong sandbox sẽ thành `~/Library/Containers/com.privacyvault.privacyVault/Data/Library/Application Support/...`. Vẫn hoạt động. **Migration**: người dùng bản Developer ID chuyển sang MAS phải "Open existing folder" (bookmark) |
| Drag-drop (`desktop_drop`) | Đọc đường dẫn trực tiếp | Sandbox cấp quyền cho URL kéo vào (*"drag and drop"* được coi là user-selected), nhưng chỉ trong phiên hiện tại. Import ngay lập tức (đã làm vậy) |
| **Delete originals** (ghi đè rồi xoá file gốc) | | Cần quyền **read-write** trên file kéo vào hoặc được chọn. Có báo cáo không đổi tên hay xoá được file kéo vào. **Phải test**; có thể phải chọn thư mục cha bằng NSOpenPanel |
| Import cả thư mục, import thư mục CalcSafe | | Chọn qua NSOpenPanel: OK |
| Export ra thư mục | | Chọn qua NSOpenPanel hoặc NSSavePanel: OK |
| Loopback media server | `network.server` chỉ có ở DebugProfile | Thêm `com.apple.security.network.server` **và** `com.apple.security.network.client` (libmpv kết nối tới `127.0.0.1`) vào entitlements MAS |
| Global hotkey (`hotkey_manager` dùng Carbon `RegisterEventHotKey`) | Cmd+Shift+L | **[Chưa xác minh]** DTS từng nói (2021) sandbox không có global hotkey, nhưng nhiều báo cáo 2025 cho thấy `RegisterEventHotKey` vẫn chạy trong app sandbox MAS. Lỗi macOS 15 chỉ xảy ra với tổ hợp chỉ có Option/Shift; Cmd+Shift không bị. **Test trên bản sandbox**; nếu fail thì ẩn tính năng ở bản MAS. https://developer.apple.com/forums/thread/790771, https://developer.apple.com/forums/thread/763878 |
| Keychain (`flutter_secure_storage`, `usesDataProtectionKeychain: false`) | | Thêm `keychain-access-groups` (`$(AppIdentifierPrefix)com.privacyvault.privacyVault`). Cân nhắc chuyển sang data protection keychain |
| Touch ID (`local_auth`) | | Dùng được trong sandbox, không cần entitlement riêng |
| Capture protection (`NSWindow.sharingType = .none`) | | Dùng được |
| Tray (`tray_manager`), `window_manager` | | Dùng được |
| "Open with external app" (`url_launcher` mở file trong `$TMPDIR/privacy_vault_plain`) | | Temp trong container; `NSWorkspace.open` một file trong container thường chạy được. **Test** |
| libmpv (`media_kit_libs_macos_video`) | dylib nằm trong bundle | Ký tất cả dylib/framework. **Không** tải code lúc chạy. `com.apple.security.cs.allow-jit` chỉ cần cho debug (Dart JIT); bản release AOT bỏ đi |
| Hardened runtime | | MAS không bắt buộc nhưng nên bật (dùng chung cấu hình với Developer ID) |
| Auto-launch, Sparkle | | Bỏ ở bản MAS |

Entitlements MAS đề xuất (`macos/Runner/Release-MAS.entitlements`):

```xml
<key>com.apple.security.app-sandbox</key><true/>
<key>com.apple.security.files.user-selected.read-write</key><true/>
<key>com.apple.security.files.bookmarks.app-scope</key><true/>
<key>com.apple.security.network.server</key><true/>
<key>com.apple.security.network.client</key><true/>
<key>keychain-access-groups</key>
<array><string>$(AppIdentifierPrefix)com.privacyvault.privacyVault</string></array>
```

Nguồn: https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox, https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.files.user-selected.read-write

#### 2.A.3 Rủi ro review: ngụy trang calculator và tính năng ẩn

- **2.3.1(a)**: *"All new features, functionality, and product changes must be described with specificity in the Notes for Review section … (generic descriptions will be rejected) and accessible for review."*
- **2.5.19**: *"Don't include any hidden, dormant, or undocumented features in your app; your app's functionality should be clear to end users and App Review."* Vi phạm có thể dẫn tới **chấm dứt tài khoản developer**.
- Nguồn: https://developer.apple.com/app-store/review/guidelines/ **[Đã xác minh 11/2026; 2.5.19 là mục mới, cần đọc kỹ]**
- Thực tế: nhiều app "calculator vault" trên iOS bị từ chối theo 2.3.1 (Accurate Metadata) hoặc 2.5.1, dù cũng có nhiều app được duyệt. https://developer.apple.com/forums/thread/701954 **[Kinh nghiệm cộng đồng]**

Cách giảm rủi ro:
1. **Mô tả công khai** ngay trong description và screenshot: "Có thể ngụy trang thành máy tính; nhập PIN rồi nhấn = để mở két". Không được giấu.
2. **Mặc định** khi cài là mở bằng password bình thường; calculator disguise là **tuỳ chọn người dùng tự bật** trong Settings và có màn giải thích.
3. *Notes for Review* ghi: các bước bật disguise, PIN demo, cách nhấn giữ `=`, nhấn giữ CLR để sang màn password, panic hotkey, decoy vault. Kèm **video demo** (link).
4. Calculator phải là calculator thật dùng được (tránh lỗi 4.2 Minimum Functionality hoặc 2.3.1).
5. Decoy vault cũng phải nêu trong Notes (là tính năng "ẩn" dễ bị hiểu nhầm nhất).
6. Không dùng tên, icon hay mô tả giả làm app Calculator của Apple (5.2 IP, 2.3.7 metadata).

#### 2.A.4 Export compliance (mã hoá)

- App dùng mã hoá **không phải của hệ điều hành** (ChaCha20-Poly1305, Argon2id qua pointycastle). Đó là thuật toán **chuẩn quốc tế**, không phải proprietary.
- Apple: đặt `ITSAppUsesNonExemptEncryption = NO` chỉ khi app không dùng mã hoá hoặc chỉ dùng loại được miễn trừ; ngược lại đặt `YES`. https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations **[Đã xác minh]**
- Bảng tài liệu của Apple (https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption **[Đã xác minh]**):

  | Thuật toán | Tài liệu |
  |------------|----------|
  | Chỉ dùng mã hoá trong Apple OS | Không cần |
  | **Thuật toán chuẩn, không có sẵn trong Apple OS** ← app này | **French encryption declaration**, chỉ khi phân phối ở **Pháp** |
  | Proprietary | CCATS (Mỹ) cùng French declaration |

- Khuyến nghị: `ITSAppUsesNonExemptEncryption = YES`. Trong App Store Connect trả lời "standard algorithms". Tải French declaration lên **hoặc** bỏ Pháp khỏi danh sách quốc gia lúc đầu. Sau khi Apple duyệt sẽ có `ITSEncryptionExportComplianceCode` để thêm vào Info.plist.
- **Annual self-classification report (BIS)**: quy định ngày 29/03/2021 bỏ yêu cầu này cho **hầu hết** sản phẩm mass-market theo 740.17(b)(1). https://www.venable.com/insights/publications/2021/03/export-administration-rules-are-revised-to-elim **[Nguồn luật sư 2021; chưa xác minh eCFR hiện hành]**. Trang Apple vẫn ghi "might alternatively be required". Cần hỏi tư vấn pháp lý nếu công ty đặt tại hoặc xuất khẩu từ Mỹ.
- Các bước này **nên làm cho cả bản ngoài store**: luật xuất khẩu Mỹ áp dụng khi phát hành qua server Mỹ (GitHub, Apple). Pháp có quy định riêng cho việc cung cấp sản phẩm mã hoá.

#### 2.A.5 App Store Connect, privacy label, giá, TestFlight

```bash
# Tạo App ID com.privacyvault.privacyVault (Certificates, IDs & Profiles), certificate
# "Apple Distribution" + "Mac Installer Distribution", provisioning profile Mac App Store.
flutter build macos --release
# Mở macos/Runner.xcworkspace → Product → Archive (scheme Release-MAS) → Distribute App → App Store Connect
# hoặc CLI:
xcodebuild -workspace macos/Runner.xcworkspace -scheme Runner -configuration Release \
  -archivePath build/PrivacyVault.xcarchive archive
xcodebuild -exportArchive -archivePath build/PrivacyVault.xcarchive \
  -exportOptionsPlist macos/ExportOptions-MAS.plist -exportPath build/mas
xcrun altool --upload-package build/mas/Privacy\ Vault.pkg --type macos \
  --apiKey $ASC_KEY_ID --apiIssuer $ASC_ISSUER_ID     # hoặc dùng Transporter
```

- **App Privacy (nutrition label)**: bản desktop **không có analytics hay ads**, nên chọn **"Data Not Collected"**. Chỉ được chọn nếu thật sự không gắn Firebase/AdMob (khác bản mobile).
- **Privacy policy URL**: bắt buộc (5.1.1), cả trong metadata **và trong app**. Thêm link trong Settings → About.
- **Screenshot macOS**: 16:10, các size 1280×800, 1440×900, 2560×1600, 2880×1800. **[Chưa xác minh danh sách hiện hành]**
- **Giá**: Free, Paid hoặc IAP. IAP trên MAS bắt buộc dùng StoreKit.
- **TestFlight cho macOS**: có sẵn (từ macOS 12). Dùng để beta test bản sandbox trước khi review.
- **Category**: Utilities hoặc Productivity. Age rating: 4+.

### 2.B Ngoài App Store: Developer ID và notarization

#### 2.B.1 Chuẩn bị

- Certificate **Developer ID Application** (và **Developer ID Installer** nếu làm `.pkg`).
- Giữ entitlements hiện tại (sandbox tắt). Bật **Hardened Runtime** (`ENABLE_HARDENED_RUNTIME = YES` trong Xcode, hoặc `--options runtime` khi ký tay).
- Hardened runtime kèm libmpv: nếu libmpv/ffmpeg cần thì có thể phải thêm `com.apple.security.cs.disable-library-validation` (khi dylib không cùng Team ID). Ký lại toàn bộ dylib bằng Team ID của mình thì không cần. **Test.**

#### 2.B.2 Lệnh build, ký, notarize, staple

```bash
# 0. Lưu credential notarytool vào keychain (một lần, hoặc dùng App Store Connect API key trong CI)
xcrun notarytool store-credentials "PV_NOTARY" \
  --apple-id "<apple-id>" --team-id "<TEAMID>" --password "<app-specific-password>"

# 1. Build
flutter build macos --release
APP="build/macos/Build/Products/Release/Privacy Vault.app"

# 2. Ký từ trong ra ngoài (dylib/framework trước, app sau). Xcode thường đã ký sẵn khi
#    cấu hình Developer ID; ký tay khi cần:
find "$APP/Contents/Frameworks" \( -name "*.dylib" -o -name "*.framework" \) -print0 | \
  xargs -0 -I{} codesign --force --timestamp --options runtime \
  --sign "Developer ID Application: <Name> (<TEAMID>)" "{}"
codesign --force --timestamp --options runtime \
  --entitlements macos/Runner/Release.entitlements \
  --sign "Developer ID Application: <Name> (<TEAMID>)" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"
codesign -dvvv "$APP" 2>&1 | grep -i "runtime"      # phải có flags=0x10000(runtime)

# 3. Tạo DMG (brew install create-dmg)
create-dmg --volname "Privacy Vault" --window-size 540 380 \
  --icon "Privacy Vault.app" 140 190 --app-drop-link 400 190 \
  "dist/PrivacyVault-1.0.0.dmg" "$APP"
codesign --timestamp --sign "Developer ID Application: <Name> (<TEAMID>)" dist/PrivacyVault-1.0.0.dmg

# 4. Notarize và staple
xcrun notarytool submit dist/PrivacyVault-1.0.0.dmg --keychain-profile "PV_NOTARY" --wait
xcrun notarytool log <submission-id> --keychain-profile "PV_NOTARY"   # nếu Invalid
xcrun stapler staple dist/PrivacyVault-1.0.0.dmg
xcrun stapler validate dist/PrivacyVault-1.0.0.dmg

# 5. Kiểm tra Gatekeeper như người dùng cuối
spctl -a -t open --context context:primary-signature -vv dist/PrivacyVault-1.0.0.dmg
spctl -a -vv "$APP"
```

Nguồn: https://developer.apple.com/documentation/security/customizing-the-notarization-workflow; lỗi thường gặp là thiếu hardened runtime hoặc thiếu timestamp.

#### 2.B.3 Cập nhật tự động: Sparkle 2

- Package Flutter `auto_updater` (bọc Sparkle trên macOS và WinSparkle trên Windows) hoặc tích hợp Sparkle trực tiếp.
- Ký appcast bằng EdDSA (`generate_keys`, `sign_update`). Private key **chỉ** để trong CI secret.
- Cần ký đúng các helper XPC của Sparkle (`Autoupdate`, `Updater.app`) bằng `--options runtime`; đây là lỗi notarize hay gặp.
- Với app bảo mật: chỉ dùng HTTPS, cần changelog và **không** tự cài khi chưa hỏi người dùng. Đây cũng là kết nối mạng **duy nhất** của app. Ghi rõ trong privacy policy và cho phép tắt.

---

## 3. Kênh khác

### 3.1 Linux

| Kênh | Công sức | Ưu | Nhược |
|------|----------|----|-------|
| **Snap Store** | Vừa | Ubuntu cài sẵn snapd, tự cập nhật, build qua Launchpad hoặc CI | Strict confinement; `password-manager-service` không tự connect; người dùng ngoài Ubuntu ít dùng |
| **Flathub** | Vừa đến cao | Kênh chuẩn cho Fedora, Mint, Steam Deck...; portal cho file | Review khắt khe; phải xác minh domain của app ID; build offline |
| **AppImage** | Thấp | 1 file chạy mọi distro | Không tự cập nhật (trừ khi dùng AppImageUpdate); không sandbox; AppImageHub ít người dùng |
| .deb / .rpm | Thấp đến vừa | Quen với người dùng Debian, Ubuntu, Fedora | Tự host repo APT/RPM nếu muốn tự cập nhật |

#### Snap (snapcraft.yaml, core24)

Flutter extension cũ chỉ hỗ trợ core18. Với core22/core24 dùng **flutter plugin cùng gnome extension**: https://snapcraft.io/docs/flutter-applications, https://documentation.ubuntu.com/snapcraft/latest/reference/extensions/gnome-extension **[Đã xác minh]**

```yaml
name: privacy-vault
base: core24
version: '1.0.0'
summary: Encrypted local vault for files, photos, videos and notes
description: |
  Privacy Vault keeps your files encrypted on your own disk. No cloud, no tracking.
grade: stable
confinement: strict
apps:
  privacy-vault:
    command: privacy_vault
    extensions: [gnome]
    plugs:
      - home                    # vault trong $HOME (auto-connect trên hầu hết distro)
      - removable-media         # vault trên USB (kết nối thủ công)
      - network-bind            # loopback media server 127.0.0.1
      - audio-playback          # libmpv
      - opengl                  # cũng có sẵn trong gnome extension
      - password-manager-service  # libsecret cho flutter_secure_storage (manual-connect)
parts:
  privacy-vault:
    plugin: flutter
    source: .
    flutter-target: lib/main.dart
    build-packages: [libmpv-dev, libsecret-1-dev, libayatana-appindicator3-dev, libkeybinder-3.0-dev]
    stage-packages: [libmpv2, libsecret-1-0, libayatana-appindicator3-1, libkeybinder-3.0-0]
```

- `password-manager-service` cho phép truy cập **toàn bộ** keyring. Reviewer thường **không cho** auto-connect và khuyên dùng portal: https://forum.snapcraft.io/t/requesting-auto-connect-for-password-manager-service-actioneer-gnome-github-actions-client/49326 **[Đã xác minh xu hướng]**. Cách làm: kiểm tra `snapctl is-connected password-manager-service`; nếu chưa kết nối thì app ẩn tính năng "unlock bằng keyring" hoặc hướng dẫn `snap connect`.
- Global hotkey (`hotkey_manager` dùng keybinder, X11) **không chạy trên Wayland** (trong hay ngoài snap đều vậy).
- `network-bind` cần cho `HttpServer.bind`; theo danh sách interface thì nó tự kết nối. **[Chưa xác minh trong lúc viết]**

#### Flathub

- Yêu cầu: https://docs.flathub.org/docs/for-app-authors/requirements. Tóm tắt: permission tối thiểu; có file **MetaInfo** (AppStream) đầy đủ; build bằng `org.flatpak.Builder`; reviewer kiểm tra **app ID gắn với domain** bạn kiểm soát (`com.privacyvault.PrivacyVault` cần sở hữu `privacyvault.com`). **[Đã xác minh nội dung chung]**
- Flutter: build phải **offline** (không tải pub hay Flutter SDK lúc build). Dùng công cụ cộng đồng `flatpak-flutter` để sinh sources. App closed-source có thể đóng gói binary dựng sẵn (`extra-data` hoặc archive). **[Chưa xác minh chính sách hiện hành cho proprietary]**
- `finish-args` gợi ý:
  ```yaml
  finish-args:
    - --socket=wayland
    - --socket=fallback-x11
    - --share=ipc
    - --device=dri
    - --socket=pulseaudio
    # Không cần --share=network: sandbox vẫn có interface loopback riêng (cần test media server)
    # File: dùng FileChooser portal (GTK tự dùng portal); tránh --filesystem=home nếu được
    # Secret: libsecret ≥0.20 tự dùng Secret portal, không cần --talk-name=org.freedesktop.secrets
  ```
- Vault ở thư mục tuỳ ý: portal trả đường dẫn qua document portal (`/run/user/.../doc/...`). Lưu lâu dài cần cơ chế tương tự bookmark, hoặc xin `--filesystem=home` kèm giải thích cho reviewer.

#### AppImage và .deb/.rpm

- AppImage: `appimagetool` hoặc `appimage-builder`; phải kèm `libmpv` và `libsecret`. Ký GPG (tuỳ chọn).
- .deb/.rpm: `flutter_distributor` (`fastforge`) tạo cả deb, rpm, AppImage từ 1 cấu hình; khai báo `Depends: libmpv2, libsecret-1-0, libayatana-appindicator3-1`.

### 3.2 Windows

| Kênh | Công sức | Ghi chú |
|------|----------|---------|
| **winget** | Thấp | §1.8. Ưu tiên |
| Chocolatey | Thấp đến vừa | Package `.nuspec` cùng script PowerShell. Có moderator review và VirusTotal scan, duyệt có thể mất vài ngày đến vài tuần. Người dùng chủ yếu là IT/dân kỹ thuật |
| Scoop | Thấp | Manifest JSON; bucket `extras` cho app GUI. Hợp với bản portable ZIP. Lưu ý: bản portable thì vault mặc định vẫn ở `%APPDATA%` |

### 3.3 macOS

| Kênh | Công sức | Ghi chú |
|------|----------|---------|
| **Homebrew Cask** | Thấp | Từ Homebrew 5.0 (11/2025), cask **không ký hoặc không qua Gatekeeper sẽ bị disable từ 09/2026**: https://brew.sh/2025/11/12/homebrew-5.0.0 **[Đã xác minh thông báo]**. Bản DMG notarized thì đạt. Repo chính có tiêu chí "notability" (độ phổ biến); nếu chưa đủ thì dùng tap riêng (`brew tap <org>/tap`) **[Chưa xác minh ngưỡng hiện hành]** |
| Setapp | Vừa | Mô hình subscription, chia doanh thu theo lượt dùng; phải tích hợp Setapp SDK và được duyệt. Hợp nếu app có bản trả phí. **[Chưa xác minh điều khoản 2026]** |

### 3.4 Đa nền tảng

- **Website riêng kèm auto-update**: kênh chính. Trang tải có SHA-256 checksum, chữ ký, changelog. Cập nhật qua Sparkle (macOS) và WinSparkle (Windows) dùng `auto_updater`; Linux thì để store hoặc package manager lo.
- **itch.io**: không phù hợp (nền tảng game, người dùng không tìm app bảo mật ở đó). Không khuyến nghị.
- **GitHub Releases**: hợp nếu open-source; các kênh winget, Homebrew và Scoop đều trỏ URL tới đây được.

### 3.5 Lộ trình đề xuất

1. **Giai đoạn 1 (MVP phát hành)**
   - Website: DMG notarized (macOS) và installer EXE/MSI đã ký (Windows); AppImage cho Linux.
   - winget và Homebrew tap riêng.
   - Hoàn thiện privacy policy cho desktop (§4.1), export compliance (§5.3).
2. **Giai đoạn 2**
   - Microsoft Store (MSIX), sau khi chuyển vault mặc định ra khỏi AppData và test loopback trong MSIX.
   - Homebrew Cask chính (khi đủ notability).
   - Auto-update (Sparkle/WinSparkle).
3. **Giai đoạn 3**
   - Mac App Store: tách flavor sandbox, security-scoped bookmark, test hotkey, chuẩn bị review notes và video.
   - Flathub và Snap Store.
4. **Tuỳ chọn**: Chocolatey, Scoop, Setapp.

Lý do: app bảo mật cần **uy tín publisher** (chữ ký, notarization) trước tiên. Các store có sandbox (MAS, Flathub) đòi refactor truy cập file, nên để sau.

---

## 4. Checklist chung trước khi phát hành

### 4.1 Privacy policy và Terms

File gốc của bản mobile: `calcsafe/privacy_policy.html`, `calcsafe/terms_of_use.html`. Cần **bản riêng cho desktop**, hoặc thêm mục "Desktop app":

- [ ] **Bỏ** các mục Google AdMob, Firebase và "anonymized analytics". Bản desktop **không có** analytics, ads hay crash reporting.
- [ ] **Bỏ** Intruder Selfie và quyền Camera (desktop không có tính năng này).
- [ ] Ghi rõ: dữ liệu chỉ lưu cục bộ; không có server; loopback `127.0.0.1` chỉ để phát media; không có kết nối Internet (trừ kiểm tra cập nhật nếu bật, ghi rõ nếu có).
- [ ] Mô tả lưu trữ: Keychain, Windows Credential Manager và libsecret dùng cho biometric unlock; file tạm được xoá khi khoá.
- [ ] Mất password và recovery code thì **không thể khôi phục** dữ liệu (zero-knowledge). Ghi trong Terms (giới hạn trách nhiệm).
- [ ] Thay email liên hệ bằng email theo domain chính thức (support@...).
- [ ] Host ở URL HTTPS ổn định, link trong app (Settings → About) và trong metadata của mọi store.
- [ ] Mục data retention và deletion (Apple 5.1.1): gỡ app hoặc xoá thư mục vault là xoá dữ liệu.
- [ ] Copyright trong `AppInfo.xcconfig` (`© 2026 com.privacyvault`) và `CompanyName` trong `Runner.rc`: đổi sang tên pháp nhân. **Chú ý**: đổi `CompanyName` sẽ đổi đường dẫn `%APPDATA%`, nên phải chốt **trước** release đầu tiên.

### 4.2 Icon

| Nền tảng | Kích thước |
|----------|------------|
| macOS app | `AppIcon.appiconset`: 16, 32, 64, 128, 256, 512, 1024 (đã có) |
| Mac App Store | 1024×1024 PNG không trong suốt góc (theo template macOS) |
| Windows exe | `windows/runner/resources/app_icon.ico`: 16, 20, 24, 32, 40, 48, 64, 256 |
| Tray Windows | `assets/tray/tray.ico`: 16, 20, 24, 32 |
| MSIX / Store | Package `msix` tự sinh từ `logo_path` (nên dùng 1024 PNG); Store listing: logo 1:1 (300×300 trở lên) |
| Linux | `hicolor` 16…512 PNG cùng SVG scalable; Flathub yêu cầu icon ≥ 128 hoặc SVG |
| Snap | `snap/gui/icon.png` 512×512 hoặc SVG |

### 4.3 Screenshot

- [ ] **Tắt capture protection** khi chụp (nếu không cửa sổ sẽ đen hoặc trống).
- [ ] Dùng vault demo với dữ liệu mẫu có bản quyền (ảnh stock miễn phí); không dùng dữ liệu thật.
- [ ] Microsoft Store: ≥ 1366×768 PNG (1–10 ảnh). Mac App Store: 16:10 (2880×1800). Flathub: khai báo trong MetaInfo, kèm caption.
- [ ] Có ít nhất 1 ảnh minh hoạ calculator disguise và chú thích rõ (2.3.1 / 2.5.19).

### 4.4 Version

`pubspec.yaml`: `version: 1.0.0+1`, tức build-name `1.0.0`, build-number `1`.

| Đích | Lấy từ | Quy tắc |
|------|--------|---------|
| macOS `CFBundleShortVersionString` | build-name `1.0.0` | |
| macOS `CFBundleVersion` | build-number `1` | Phải **tăng** mỗi lần upload App Store Connect hoặc TestFlight |
| Windows exe VERSIONINFO | `1.0.0` + build `1`, ra `1.0.0.1` | Flutter tự map |
| MSIX `Version` | `msix_version` (cấu hình riêng!) | Dạng `Major.Minor.Build.Revision`; **Revision phải là 0** cho Store. Đề xuất `1.0.<build-number>.0`, ví dụ `1.0.1.0` |
| winget | `PackageVersion: 1.0.0` | |
| Snap/Flatpak | `version:` hoặc MetaInfo `<release version="1.0.0">` | |

Đề xuất: CI truyền `--build-name` và `--build-number` (build-number = số pipeline) và sinh `msix_version` tự động; chỉ có **một** nguồn version.

### 4.5 Secrets ký code trong CI

- [ ] **Không bao giờ** commit chứng chỉ (`.p12`, `.pfx`), private key Sparkle, API key App Store Connect hay credential Azure.
- [ ] Lưu ở **CI variables masked + protected** (GitLab) hoặc **Encrypted secrets / Environments có reviewer** (GitHub); chỉ chạy job ký trên branch hoặc tag được bảo vệ.
- [ ] macOS: import `.p12` (base64 trong biến) vào keychain tạm của runner, xoá keychain cuối job. Notarize bằng **App Store Connect API key** (`notarytool --key --key-id --issuer`) thay cho Apple ID và mật khẩu.
- [ ] Windows: ưu tiên ký qua **cloud HSM** hoặc Azure Artifact Signing (không có file private key trên runner).
- [ ] Phân quyền: chỉ maintainer được sửa biến ký code; xoay vòng key định kỳ; lưu nhật ký các lần ký.

---

## 5. Phụ lục

### 5.1 Checklist nhanh theo kênh

**Website (Windows + macOS)**
- [ ] Developer ID Application, hardened runtime, notarize, staple, DMG
- [ ] Windows: chứng chỉ OV hoặc Artifact Signing; signtool có timestamp; Inno Setup/WiX hỗ trợ silent install
- [ ] Trang tải có SHA-256, changelog, link privacy policy

**Microsoft Store**
- [ ] Tài khoản Partner Center (Company 99 USD hoặc Individual miễn phí)
- [ ] Reserve tên "Privacy Vault" (chuẩn bị tên dự phòng)
- [ ] Vault mặc định **không** nằm trong AppData ảo hoá
- [ ] Test loopback media server trong MSIX đã cài
- [ ] Giải thích `runFullTrust`; notes cho certification (calculator disguise, PIN demo)
- [ ] Đã chạy WACK; screenshot ≥ 1366×768; IARC; privacy URL

**Mac App Store**
- [ ] Flavor sandbox; security-scoped bookmark; test delete-originals, hotkey, keychain, loopback
- [ ] `ITSAppUsesNonExemptEncryption = YES` kèm French declaration (hoặc loại Pháp)
- [ ] App Privacy: Data Not Collected; privacy URL trong app
- [ ] Review notes và video demo cho disguise và decoy; disguise tắt mặc định
- [ ] Bỏ Sparkle, bỏ auto-launch; TestFlight

**Linux**
- [ ] Snap: plugs, xử lý `password-manager-service` chưa kết nối
- [ ] Flathub: domain app ID, MetaInfo, build offline, portal
- [ ] AppImage và deb/rpm qua fastforge

### 5.2 Nguồn chính đã dùng

- Microsoft Store miễn phí cho cá nhân: https://blogs.windows.com/windowsdeveloper/2025/09/10/free-developer-registration-for-individual-developers-on-microsoft-store/
- MSIX submission: https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msix/create-app-submission
- MSI/EXE submission: https://learn.microsoft.com/en-us/windows/apps/publish/publish-your-app/msi/create-app-submission
- Loopback và IPC cho packaged app: https://learn.microsoft.com/en-us/windows/apps/develop/communication/interprocess-communication
- MSIX containerization (full trust): https://learn.microsoft.com/windows/msix/msix-containerization-overview
- Capabilities: https://learn.microsoft.com/en-us/windows/uwp/packaging/app-capability-declarations
- Screenshot Store: https://learn.microsoft.com/en-us/windows/uwp/publish/app-screenshots-and-images
- Code signing options và Artifact Signing: https://learn.microsoft.com/windows/apps/package-and-deploy/code-signing-options, https://azure.microsoft.com/pricing/details/artifact-signing/
- winget repository: https://learn.microsoft.com/windows/package-manager/package/repository
- Package msix: https://pub.dev/packages/msix
- Apple App Review Guidelines (2.3.1, 2.4.5, 2.5.19, 5.1.1): https://developer.apple.com/app-store/review/guidelines/
- Apple export compliance: https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations, https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption
- BIS 2021 bỏ báo cáo mass-market: https://www.venable.com/insights/publications/2021/03/export-administration-rules-are-revised-to-elim
- macOS sandbox file access: https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox
- Hotkey trong sandbox (forum): https://developer.apple.com/forums/thread/790771, https://developer.apple.com/forums/thread/763878
- Notarization workflow: https://developer.apple.com/documentation/security/customizing-the-notarization-workflow
- Homebrew 5.0 (Gatekeeper cho cask): https://brew.sh/2025/11/12/homebrew-5.0.0
- Snapcraft Flutter và GNOME extension: https://snapcraft.io/docs/flutter-applications, https://documentation.ubuntu.com/snapcraft/latest/reference/extensions/gnome-extension
- Snap `password-manager-service`: https://forum.snapcraft.io/t/requesting-auto-connect-for-password-manager-service-actioneer-gnome-github-actions-client/49326
- Flathub requirements: https://docs.flathub.org/docs/for-app-authors/requirements
- path_provider_windows (đường dẫn AppData): https://github.com/flutter/packages/blob/main/packages/path_provider/path_provider_windows/lib/src/path_provider_windows_real.dart
