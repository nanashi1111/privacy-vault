# Privacy Vault: kế hoạch phân phối và kiếm tiền ngoài store chính thức

> Tài liệu định hướng, soạn ngày 2026-11-15. Phí, chính sách và quy định thuế thay đổi thường xuyên: **kiểm tra lại số liệu trước khi ra quyết định**. Phần phát hành lên Microsoft Store / Mac App Store xem `publishing-guide.md`.

Với app desktop, phát hành ngoài store là cách rất phổ biến, nhất là với app bảo mật/riêng tư, vì người dùng nhóm này thường tin bản tải trực tiếp từ nhà phát triển.

---

## 1. Kênh phân phối (ngoài Microsoft Store / Mac App Store)

| Kênh | Nền tảng | Thu tiền được không | Ghi chú |
|---|---|---|---|
| **Website riêng, tải trực tiếp** | Cả 3 | ✅ Toàn quyền | Kênh chính. Cần DMG đã ký + notarize (macOS), EXE/MSI đã ký (Windows), AppImage/.deb (Linux) |
| **Homebrew Cask** | macOS | Gián tiếp | Miễn phí; trỏ về file tải trên web. Từ 9/2026 bắt buộc đã notarize (cask không qua Gatekeeper bị vô hiệu hóa) |
| **winget / Chocolatey / Scoop** | Windows | Gián tiếp | Miễn phí, người dùng kỹ thuật hay dùng |
| **Flathub / Snap Store / AppImageHub** | Linux | Hạn chế (chủ yếu nhận donate) | Tốt để có người dùng, ít doanh thu |
| **Setapp** | macOS (có Windows beta) | ✅ Chia doanh thu theo mức sử dụng | Store dạng gói thuê bao, không phải của Apple. Hợp với app tiện ích |
| **itch.io, Gumroad storefront** | Cả 3 | ✅ | Dễ bắt đầu, nhưng đối tượng ít phù hợp |
| **Bundle / deal** (AppSumo, StackSocial, BundleHunt) | Cả 3 | ✅ Một lần | Kéo nhiều người dùng nhanh, giá thấp |

Homebrew, winget và Scoop chỉ là kênh *cài đặt*: người dùng vẫn mua license qua website.

---

## 2. Cách thu tiền: dùng "Merchant of Record" (MoR)

Bán phần mềm toàn cầu khó nhất ở khâu thuế VAT/GST của từng nước, hoàn tiền và chống gian lận. MoR đứng ra bán thay bạn, lo thuế, thanh toán thẻ/PayPal và hóa đơn, rồi trả tiền về cho bạn.

| Dịch vụ | Phí (tham khảo, cần kiểm tra lại) | Điểm mạnh |
|---|---|---|
| **Paddle** | ~5% + $0.50/giao dịch | Chuẩn cho app desktop, có sẵn license và trial |
| **Lemon Squeezy** (thuộc Stripe) | ~5% + $0.50 | Có sẵn tạo license key và API kích hoạt, dễ dùng |
| **FastSpring** | Thương lượng, khoảng 6–9% | Lâu năm trong mảng phần mềm |
| **Gumroad** | ~10% | Đơn giản nhất, phí cao |
| **Polar** | ~4% + phí cổng | Hợp nếu đi theo hướng open source |

- So với 15–30% của các store, MoR rẻ hơn nhiều.
- Nhận tiền ở Việt Nam thường qua chuyển khoản ngân hàng, PayPal hoặc Payoneer, tùy dịch vụ. Cần kiểm tra trước khi đăng ký.

---

## 3. Mô hình kiếm tiền

**Nguyên tắc:** đã là app riêng tư thì **không chạy quảng cáo, không telemetry** trên desktop. Bản mobile đang có AdMob/Firebase; bản desktop không dùng.

1. **Freemium + mua một lần** (khuyên dùng để bắt đầu)
   - **Free:** 1 vault, giới hạn số file (ví dụ 100 file hoặc 2 GB).
   - **Pro** (một lần, khoảng $19–39): không giới hạn, giao diện máy tính, vault giả, Touch ID / Windows Hello, backup, import từ CalcSafe.
   - Cập nhật miễn phí trong 1–2 năm hoặc trong một bản lớn; bản lớn tiếp theo giảm giá cho người đã mua.
2. **Thuê bao:** chỉ hợp lý khi có dịch vụ chạy liên tục.
   - **Đồng bộ mã hóa đầu-cuối** giữa desktop và CalcSafe mobile.
   - Backup lên cloud (server chỉ giữ dữ liệu đã mã hóa).
   - Đây là tính năng có giá trị nhất để thu phí định kỳ.
3. **Gói mobile + desktop:** một license cho cả CalcSafe mobile Pro và Privacy Vault desktop, giúp bán chéo hai sản phẩm.
4. **License doanh nghiệp / nhóm:** văn phòng luật, phòng khám, kế toán, nhà báo. Bán theo số máy, có hóa đơn công ty, giá cao hơn bản cá nhân.
5. **Open-core / donate:** mở mã nguồn `vault_core` (phần mã hóa) để tăng uy tín, giữ đóng các tính năng Pro. Nhận thêm donate qua GitHub Sponsors / Open Collective.

---

## 4. Việc kỹ thuật cần làm trong app

- [ ] **License offline:**
  - License là một file hoặc chuỗi được ký **Ed25519** trên server; app chỉ chứa khóa công khai để kiểm tra chữ ký.
  - Không gọi về server mỗi lần mở app.
  - Tùy chọn kích hoạt một lần qua API của Lemon Squeezy/Paddle để giới hạn số máy.
- [ ] **Giới hạn tính năng Free/Pro** và màn hình nâng cấp trong app.
- [ ] **Không bao giờ khóa dữ liệu của người dùng:** hết trial hay license thì vẫn **mở, xem và export** được vault; chỉ khóa tính năng Pro và việc thêm file mới. Đây là điều bắt buộc về mặt đạo đức và uy tín.
- [ ] **Trial 14 ngày** kiểm tra cục bộ. Chấp nhận việc có người bẻ khóa, không đầu tư vào DRM nặng.
- [ ] **Tự cập nhật:** Sparkle trên macOS, WinSparkle hoặc updater riêng trên Windows; bản cập nhật phải có chữ ký.
- [ ] **Ký số (gần như bắt buộc khi phát hành ngoài store):**
  - Apple Developer Program **$99/năm** để notarize. Không có thì Gatekeeper chặn app.
  - Chứng chỉ ký code Windows (OV) khoảng vài trăm USD/năm. Không có thì SmartScreen cảnh báo "unknown publisher". Azure Artifact Signing hiện chỉ nhận cá nhân ở Mỹ và Canada.

---

## 5. Xây dựng lòng tin khi không có store đứng sau

- [ ] Trang **whitepaper bảo mật**: Argon2id, ChaCha20-Poly1305 theo chunk, định dạng vault v2, những gì app *không* bảo vệ được (malware trên máy, SSD còn dữ liệu cũ, app khác giữ bản sao).
- [ ] Mở mã nguồn `vault_core` và mời người khác review; khi có doanh thu thì thuê **audit độc lập**.
- [ ] Công bố checksum SHA-256 cho từng bản phát hành, ký bằng khóa công khai.
- [ ] Privacy policy ngắn và rõ ràng: "không telemetry, không tài khoản, dữ liệu không rời máy".

---

## 6. Pháp lý (Việt Nam)

- [ ] Cần **hộ kinh doanh hoặc công ty** để nhận tiền hợp lệ và khai thuế thu nhập. MoR lo VAT ở nước người mua, nhưng doanh thu vẫn phải kê khai ở Việt Nam.
- [ ] Cần EULA, chính sách hoàn tiền và privacy policy riêng cho desktop. Bản hiện có của mobile còn nhắc AdMob/Firebase/intruder selfie, phải viết lại.
- [ ] Quy định xuất khẩu phần mềm mã hóa: xem `publishing-guide.md`. Nên hỏi lại chuyên gia pháp lý trước khi bán ở quy mô lớn.

---

## 7. Lộ trình gợi ý

| Giai đoạn | Việc chính |
|---|---|
| **Tháng 1** | Landing page; bản tải macOS (đã notarize) và Windows (đã ký); Paddle hoặc Lemon Squeezy; freemium + Pro một lần; đăng Homebrew Cask và winget |
| **Tháng 2–3** | Ra mắt trên Product Hunt, Hacker News (Show HN), Reddit (r/privacy, r/macapps, r/software); viết blog về thiết kế bảo mật |
| **Sau đó** | Gói chung với CalcSafe mobile; đồng bộ mã hóa (thuê bao); license doanh nghiệp; cân nhắc Setapp |
| **Song song** | Khi đã có tập người dùng, đưa lên Microsoft Store / Mac App Store (các điểm cần sửa trước khi nộp trong `publishing-guide.md`) |

---

## 8. Việc tiếp theo có thể làm ngay

- [ ] Module license offline (ký Ed25519, kích hoạt qua Lemon Squeezy/Paddle)
- [ ] Giới hạn tính năng Free/Pro và màn hình nâng cấp trong app
- [ ] Landing page tĩnh để bán app
- [ ] Privacy policy, EULA và chính sách hoàn tiền cho bản desktop
