BACKUP_DIR := ./backup
DATE       := $(shell date +%Y-%m-%d_%H-%M)

.PHONY: all init backup apps desktop extensions vscode dotfiles extra restore-desktop restore-vscode status clean

all: backup

backup: apps desktop extensions vscode dotfiles extra
	@echo "✅ Semua backup selesai disimpan di $(BACKUP_DIR) ($(DATE))"

init:
	@mkdir -p $(BACKUP_DIR)/apt-sources $(BACKUP_DIR)/apt-keyrings $(BACKUP_DIR)/vscode $(BACKUP_DIR)/dotfiles

apps: init
	@echo "📦 Menyimpan daftar aplikasi (APT, Snap, Flatpak)..."
	@apt-mark showmanual | sort > $(BACKUP_DIR)/apt-manual.txt
	@dpkg --print-foreign-architectures > $(BACKUP_DIR)/dpkg-foreign-arch.txt
	@cp -r /etc/apt/sources.list.d/* $(BACKUP_DIR)/apt-sources/ 2>/dev/null || true
	@cp -r /etc/apt/keyrings/* $(BACKUP_DIR)/apt-keyrings/ 2>/dev/null || true
	@if command -v snap >/dev/null 2>&1; then \
		snap list > $(BACKUP_DIR)/snap-list-full.txt; \
		awk 'NR>1 && $$1 !~ /^(bare|core|snapd|gnome-|gtk-common-themes|mesa-|firmware-updater|snap-store)/ {flag=""; if ($$NF ~ /classic/) flag="--classic"; else if ($$4 ~ /edge/) flag="--edge"; if ($$NF ~ /disabled/) print "# " $$1, flag, "(disabled)"; else print $$1, flag}' $(BACKUP_DIR)/snap-list-full.txt > $(BACKUP_DIR)/snap-install.txt; \
	fi
	@if command -v flatpak >/dev/null 2>&1; then \
		flatpak list --app --columns=application > $(BACKUP_DIR)/flatpak-list.txt; \
	fi

desktop: init
	@echo "🖥️  Menyimpan konfigurasi desktop GNOME & tampilan..."
	@dconf dump / > $(BACKUP_DIR)/gnome-dconf-full.ini
	@dconf dump /org/gnome/shell/extensions/ > $(BACKUP_DIR)/gnome-extensions-settings.ini
	@dconf dump /org/gnome/desktop/interface/ > $(BACKUP_DIR)/gnome-interface.ini
	@dconf dump /org/gnome/desktop/wm/keybindings/ > $(BACKUP_DIR)/gnome-keybindings-wm.ini
	@dconf dump /org/gnome/settings-daemon/plugins/media-keys/ > $(BACKUP_DIR)/gnome-keybindings-custom.ini
	@tar -czf $(BACKUP_DIR)/themes-icons-fonts.tar.gz -C $(HOME) .themes .icons .local/share/fonts .local/share/icons .local/share/themes 2>/dev/null || true

extensions: init
	@echo "🧩 Menyimpan ekstensi GNOME Shell..."
	@gnome-extensions list --enabled | sort > $(BACKUP_DIR)/gnome-extensions-enabled.txt
	@gnome-extensions list | sort > $(BACKUP_DIR)/gnome-extensions-all.txt
	@if [ -d "$(HOME)/.local/share/gnome-shell/extensions" ]; then \
		tar -czf $(BACKUP_DIR)/gnome-local-extensions.tar.gz -C $(HOME)/.local/share/gnome-shell extensions; \
	fi

vscode: init
	@echo "💻 Menyimpan konfigurasi & 38 ekstensi VS Code..."
	@if command -v code >/dev/null 2>&1; then \
		code --list-extensions | sort > $(BACKUP_DIR)/vscode/extensions.txt; \
		code --list-extensions --show-versions | sort > $(BACKUP_DIR)/vscode/extensions-versions.txt; \
	fi
	@cp $(HOME)/.config/Code/User/*.json $(BACKUP_DIR)/vscode/ 2>/dev/null || true
	@if [ -d "$(HOME)/.config/Code/User/snippets" ]; then \
		cp -r "$(HOME)/.config/Code/User/snippets" $(BACKUP_DIR)/vscode/; \
	fi

dotfiles: init
	@echo "⚙️  Menyimpan dotfiles, autostart, & shortcut lokal..."
	@for f in .bashrc .bash_aliases .zshrc .profile .gitconfig .tmux.conf; do \
		[ -f "$(HOME)/$$f" ] && cp "$(HOME)/$$f" $(BACKUP_DIR)/dotfiles/; \
	done
	@if [ -f "$(HOME)/.ssh/config" ]; then \
		cp "$(HOME)/.ssh/config" $(BACKUP_DIR)/dotfiles/ssh_config; \
	fi
	@if [ -d "$(HOME)/.config/autostart" ]; then \
		cp -a "$(HOME)/.config/autostart" $(BACKUP_DIR)/dotfiles/; \
	fi
	@if [ -d "$(HOME)/.local/share/applications" ]; then \
		cp -a "$(HOME)/.local/share/applications" $(BACKUP_DIR)/dotfiles/local-applications; \
	fi
	@if [ -d "$(HOME)/.config/xpad" ]; then \
		cp -a "$(HOME)/.config/xpad" $(BACKUP_DIR)/dotfiles/xpad; \
	fi

extra: init
	@echo "🔧 Menyimpan daftar AppImage, NVM, & environment tambahan..."
	@if [ -d "$(HOME)/Applications" ]; then \
		ls -1 "$(HOME)/Applications" > $(BACKUP_DIR)/local-applications-dir.txt; \
	fi
	@if [ -d "$(HOME)/.nvm/versions/node" ]; then \
		ls -1 "$(HOME)/.nvm/versions/node" > $(BACKUP_DIR)/nvm-versions.txt; \
	fi
	@crontab -l > $(BACKUP_DIR)/crontab.txt 2>/dev/null || true
	@command -v pip >/dev/null 2>&1 && pip list --user > $(BACKUP_DIR)/pip-user.txt 2>/dev/null || true

restore-desktop:
	@echo "🔄 Mengembalikan ekstensi lokal & konfigurasi GNOME..."
	@if [ -f "$(BACKUP_DIR)/gnome-local-extensions.tar.gz" ]; then \
		mkdir -p $(HOME)/.local/share/gnome-shell; \
		tar -xzf $(BACKUP_DIR)/gnome-local-extensions.tar.gz -C $(HOME)/.local/share/gnome-shell; \
	fi
	@if [ -f "$(BACKUP_DIR)/themes-icons-fonts.tar.gz" ]; then \
		tar -xzf $(BACKUP_DIR)/themes-icons-fonts.tar.gz -C $(HOME); \
	fi
	@if [ -f "$(BACKUP_DIR)/gnome-dconf-full.ini" ]; then \
		dconf load / < $(BACKUP_DIR)/gnome-dconf-full.ini; \
	fi
	@echo "✅ Konfigurasi GNOME dipulihkan. Logout & login ulang agar ekstensi Wayland aktif."

restore-vscode:
	@echo "🔄 Menginstal ulang ekstensi & konfigurasi VS Code..."
	@if [ -f "$(BACKUP_DIR)/vscode/extensions.txt" ]; then \
		cat $(BACKUP_DIR)/vscode/extensions.txt | xargs -n 1 code --install-extension; \
	fi
	@mkdir -p $(HOME)/.config/Code/User
	@cp $(BACKUP_DIR)/vscode/*.json $(HOME)/.config/Code/User/ 2>/dev/null || true
	@cp -r $(BACKUP_DIR)/vscode/snippets $(HOME)/.config/Code/User/ 2>/dev/null || true

status:
	@ls -lh $(BACKUP_DIR) $(BACKUP_DIR)/vscode $(BACKUP_DIR)/dotfiles 2>/dev/null || echo "Belum ada folder backup."

clean:
	@rm -rf $(BACKUP_DIR)
	@echo "🗑️  Folder $(BACKUP_DIR) dibersihkan."
