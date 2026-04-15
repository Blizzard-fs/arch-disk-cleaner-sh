#!/usr/bin/env bash
# disk-cleanup.sh — disk usage overview and cleanup candidates

HR="─────────────────────────────────────────────────────────"

echo "$HR"
echo " DISK USAGE SUMMARY"
echo "$HR"
df -h --output=source,fstype,size,used,avail,pcent,target \
  | grep -v tmpfs | grep -v devtmpfs | grep -v efivarfs \
  | grep -v "^Filesystem" | { echo "SOURCE          FSTYPE  SIZE  USED  AVAIL  USE%  MOUNT"; cat; } 2>/dev/null || df -h

echo ""
echo "$HR"
echo " TOP 20 LARGEST DIRECTORIES (under /home)"
echo "$HR"
du -h --max-depth=4 /home 2>/dev/null | sort -rh | head -20

echo ""
echo "$HR"
echo " TOP 20 LARGEST FILES (under /home)"
echo "$HR"
find /home -type f -not -path '*/.git/*' -printf '%b\t%p\n' 2>/dev/null \
  | sort -rn | head -20 \
  | awk '{b=$1*512; if(b>=1073741824) printf "%.1fG\t%s\n",b/1073741824,$2; else printf "%.0fM\t%s\n",b/1048576,$2}'

echo ""
echo "$HR"
echo " PACKAGE MANAGER CACHE"
echo "$HR"

# pacman cache
if command -v pacman &>/dev/null; then
  PKG_CACHE="/var/cache/pacman/pkg"
  CACHE_SIZE=$(du -sh "$PKG_CACHE" 2>/dev/null | cut -f1)
  PKG_COUNT=$(ls "$PKG_CACHE" 2>/dev/null | wc -l)
  echo "pacman cache: $CACHE_SIZE  ($PKG_COUNT files)"
  echo "  -> Clean old versions: sudo paccache -r"
  echo "  -> Wipe all cache:     sudo pacman -Scc"
fi

# yay / AUR cache
if command -v yay &>/dev/null; then
  YAY_CACHE="$HOME/.cache/yay"
  if [ -d "$YAY_CACHE" ]; then
    YAY_SIZE=$(du -sh "$YAY_CACHE" 2>/dev/null | cut -f1)
    echo "yay cache:    $YAY_SIZE  ($YAY_CACHE)"
    echo "  -> Clean:              yay -Sc"
  fi
fi

# pip cache
if command -v pip &>/dev/null || command -v pip3 &>/dev/null; then
  PIP_CACHE=$(pip cache dir 2>/dev/null || pip3 cache dir 2>/dev/null)
  if [ -d "$PIP_CACHE" ]; then
    PIP_SIZE=$(du -sh "$PIP_CACHE" 2>/dev/null | cut -f1)
    echo "pip cache:    $PIP_SIZE  ($PIP_CACHE)"
    echo "  -> Clean:              pip cache purge"
  fi
fi

# npm cache
if command -v npm &>/dev/null; then
  NPM_CACHE=$(npm config get cache 2>/dev/null)
  if [ -d "$NPM_CACHE" ]; then
    NPM_SIZE=$(du -sh "$NPM_CACHE" 2>/dev/null | cut -f1)
    echo "npm cache:    $NPM_SIZE  ($NPM_CACHE)"
    echo "  -> Clean:              npm cache clean --force"
  fi
fi

# docker
if command -v docker &>/dev/null && docker info &>/dev/null 2>&1; then
  echo ""
  echo "Docker disk usage:"
  docker system df 2>/dev/null
  echo "  -> Prune unused:       docker system prune -a"
fi

echo ""
echo "$HR"
echo " JOURNAL LOGS"
echo "$HR"
if command -v journalctl &>/dev/null; then
  JOURNAL_SIZE=$(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+ [KMGT]?B' | tail -1)
  [ -z "$JOURNAL_SIZE" ] && JOURNAL_SIZE=$(du -sh /var/log/journal 2>/dev/null | cut -f1)
  echo "Journal size: ${JOURNAL_SIZE:-unknown (try sudo)}"
  echo "  -> Trim to 500M:       sudo journalctl --vacuum-size=500M"
  echo "  -> Keep 2 weeks only:  sudo journalctl --vacuum-time=2weeks"
fi

echo ""
echo "$HR"
echo " TRASH"
echo "$HR"
TRASH_DIR="$HOME/.local/share/Trash/files"
if [ -d "$TRASH_DIR" ]; then
  TRASH_SIZE=$(du -sh "$TRASH_DIR" 2>/dev/null | cut -f1)
  TRASH_COUNT=$(ls "$TRASH_DIR" 2>/dev/null | wc -l)
  echo "Trash: $TRASH_SIZE  ($TRASH_COUNT items)"
  echo "  -> Empty:              rm -rf ~/.local/share/Trash/*"
fi

echo ""
echo "$HR"
echo " COMMON CLEANUP CANDIDATES IN HOME"
echo "$HR"
CANDIDATES=(
  "$HOME/.cache"
  "$HOME/.thumbnails"
  "$HOME/.local/share/recently-used.xbel"
  "$HOME/.config/google-chrome/Default/Cache"
  "$HOME/.config/chromium/Default/Cache"
  "$HOME/.mozilla/firefox"
  "$HOME/.gradle/caches"
  "$HOME/.m2/repository"
)
for DIR in "${CANDIDATES[@]}"; do
  if [ -e "$DIR" ]; then
    SIZE=$(du -sh "$DIR" 2>/dev/null | cut -f1)
    printf "%-10s %s\n" "$SIZE" "$DIR"
  fi
done

echo ""
echo "$HR"
