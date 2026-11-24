# Expandable Filter & Search Button Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menggabungkan kolom pencarian laporan, filter status, dan filter gedung ke dalam satu tombol bulat beranimasi putar di pojok kiri bawah tab "Laporan Saya", yang ketika ditekan akan memanjang horizontal lurus ke kanan sejajar hingga ujung tab "Semua Mahasiswa".

**Architecture:** 
- State internal di `_StudentReportsListScreenState` (`_isFilterMenuOpen`, `_isSearchingFilter`).
- Tombol bulat 42x42px dengan `AnimatedRotation` (rotasi 180 derajat).
- Container menu memanjang ke kanan menggunakan `AnimatedSize` + `ClipRect` (anti overflow saat transisi animasi).
- Di dalam menu terdapat 3 aksi: Search Button/Inline TextField, Dropdown Status (`PopupMenuButton`), Dropdown Gedung (`PopupMenuButton`), serta Reset Button.
- Indikator aktif (badge dot) pada tombol bulat jika ada filter/search yang sedang aktif saat menu tertutup.

**Tech Stack:** Flutter 3.13+, Dart, Material Design 3, native Flutter animation widgets (`AnimatedRotation`, `AnimatedSize`).

**Spec:** Permintaan pengguna (Opsi 1): Tombol bulat berputar di bawah Laporan Saya, memanjang ke kanan sampai bawah Semua Mahasiswa, berisi opsi search dan filter yang dapat ditutup kembali.

## Global Constraints
- Tetap mematuhi prinsip **Ponytail** (widget bawaan Flutter tanpa package tambahan).
- Mematuhi **UI/UX Pro Max** & **Anti-Slop** (target sentuh 44px+, kontras WCAG AA, palet warna Forest Green `#15803D`, border halus).
- Semua test harus lulus (`flutter test` 100% pass) dan `flutter analyze` 0 issues.

---

### Task 1: Implementasi Tombol Bulat Berputar & Menu Filter Horizontal di `lib/screens/student_views.dart`

**Files:**
- Modify: `lib/screens/student_views.dart`

**Interfaces:**
- Consumes: `_selectedTab`, `_filterStatus`, `_filterBuilding`, `_searchQuery`, `_searchController`, `availableStatusFilters`
- Produces: `_isFilterMenuOpen`, `_isSearchingFilter`, `_buildFilterBar()`, `_buildFilterCircleButton()`, `_buildExpandedFilterMenu()`

- [ ] **Step 1: Tambahkan state `_isFilterMenuOpen` dan `_isSearchingFilter` di `_StudentReportsListScreenState`**
- [ ] **Step 2: Ganti widget Search Bar dan Row Filter lama dengan `_buildFilterBar()`**
- [ ] **Step 3: Buat widget `_buildFilterCircleButton()` dengan `AnimatedRotation` dan badge indikator aktif**
- [ ] **Step 4: Buat widget `_buildExpandedFilterMenu()` dengan `AnimatedSize`, kapsul Search, Status Dropdown, Gedung Dropdown, dan Reset Button**
- [ ] **Step 5: Verifikasi analisis kode dengan `flutter analyze`**

---

### Task 2: Perbarui & Tambahkan Widget Test di `test/widget_test.dart`

**Files:**
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: `Key('filter_circle_button')`, `Key('filter_expanded_menu')`, dropdown status & gedung
- Produces: Test case interaksi buka-tutup tombol bulat, rotasi animasi, pencarian, pemilihan filter status & gedung, dan reset filter.

- [ ] **Step 1: Sesuaikan langkah pengujian filter di `test/widget_test.dart` agar mengetuk tombol bulat terlebih dahulu sebelum memilih filter**
- [ ] **Step 2: Jalankan `flutter test` dan pastikan seluruh test suite lulus (PASS)**
- [ ] **Step 3: Commit perubahan ke Git**
