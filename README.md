# Ubuntu 24.04 LTS Backup Automation (`Makefile`)

Utilitas berbasis `Makefile` untuk mencadangkan konfigurasi **Ubuntu 24.04.5 LTS (GNOME Wayland)**, daftar aplikasi (APT, Snap, Flatpak), ekstensi GNOME, ekstensi & konfigurasi VS Code, serta dotfiles dan autostart.

## Struktur Direktori

```text
ubuntu-backup/
├── Makefile          # Otomasi perintah backup & restore
├── README.md         # Dokumentasi penggunaan
├── .gitignore        # Filter file sensitif & arsip biner
└── backup/           # Hasil generate otomatis (dibuat saat make dijalankan)
    ├── apt-manual.txt
    ├── dpkg-foreign-arch.txt
    ├── apt-sources/
    ├── apt-keyrings/
    ├── snap-install.txt
    ├── flatpak-list.txt
    ├── gnome-dconf-full.ini
    ├── gnome-extensions-settings.ini
    ├── gnome-extensions-enabled.txt
    ├── gnome-local-extensions.tar.gz
    ├── themes-icons-fonts.tar.gz
    ├── local-applications-dir.txt
    ├── nvm-versions.txt
    ├── vscode/
    └── dotfiles/
```

## Daftar Perintah `make`

| Perintah | Deskripsi |
| :--- | :--- |
| `make` / `make backup` | Jalankan seluruh proses backup sekaligus |
| `make apps` | Simpan daftar paket APT manual, arsitektur `i386`, repo/keyrings, Snap user apps, & Flatpak |
| `make desktop` | Dump konfigurasi `dconf` GNOME, pengaturan ekstensi, keybindings, tema, ikon, & font |
| `make extensions` | Simpan daftar ekstensi aktif & arsip ekstensi GNOME lokal (`~/.local/share/gnome-shell/extensions`) |
| `make vscode` | Simpan daftar ekstensi VS Code beserta file JSON konfigurasi (`settings.json`, `mcp.json`, dll.) |
| `make dotfiles` | Salin `.bashrc`, `.gitconfig`, `.profile`, `~/.config/autostart`, shortcut `.desktop` lokal, & `xpad` |
| `make extra` | Catat daftar file di `~/Applications`, versi Node di NVM, `pip --user`, & `crontab` |
| `make restore-desktop` | Pulihkan arsip ekstensi lokal, tema/font, & konfigurasi `dconf` GNOME |
| `make restore-vscode` | Install ulang seluruh ekstensi VS Code & kembalikan file konfigurasi JSON |
| `make status` | Cek ukuran dan daftar file di dalam folder `backup/` |
| `make clean` | Hapus seluruh folder `backup/` |

## Panduan Restore di Instalasi Ubuntu Baru

### 1. Restore Aplikasi (APT, Snap, Flatpak)

```bash
# Aktifkan arsitektur i386 (untuk wine32:i386) & kembalikan repo/paket APT
while read -r arch; do sudo dpkg --add-architecture "$arch"; done < backup/dpkg-foreign-arch.txt
sudo cp backup/apt-sources/* /etc/apt/sources.list.d/ 2>/dev/null || true
sudo cp backup/apt-keyrings/* /etc/apt/keyrings/ 2>/dev/null || true
sudo apt update && xargs -a backup/apt-manual.txt sudo apt install -y

# Install aplikasi Snap (otomatis melewati baris komentar / disabled)
grep -v '^#' backup/snap-install.txt | while read -r pkg flag; do
  [ -n "$pkg" ] && sudo snap install "$pkg" $flag
done

# Install aplikasi Flatpak (Zotero)
xargs -a backup/flatpak-list.txt flatpak install -y flathub
```

### 2. Restore Desktop GNOME & Ekstensi

```bash
make restore-desktop
```

Logout dan login kembali agar sesi GNOME Wayland memuat ulang `blur-my-shell`, `dash-to-dock`, dan `Vitals`.

### 3. Restore VS Code & Dotfiles

```bash
make restore-vscode
```

Salin file dari `backup/dotfiles/` ke direktori `~` dan `~/.config/` sesuai kebutuhan, lalu jalankan `source ~/.bashrc`.

## Catatan Keamanan

- Private key SSH (`~/.ssh/id_*`) dan file `.env` **tidak** disalin oleh skrip ini.
- Periksa isi `backup/vscode/mcp.json` dan `backup/dotfiles/xpad/` sebelum melakukan `git push` ke repositori publik.