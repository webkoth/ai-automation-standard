#!/usr/bin/env bash
# AIAS infra-audit · коллектор хоста. ТОЛЬКО ЧТЕНИЕ.
# Запуск: ssh <host> 'bash -s' < collect-host.sh > raw/hosts/<name>.md
# Печатает markdown в stdout. Значения переменных окружения и секреты не выводятся никогда:
# из .env берутся только имена ключей. Всё, что требует sudo, пробуется через `sudo -n`
# и молча пропускается, если пароль нужен.
set -u
S() { printf '\n## %s\n\n' "$1"; }
# Маскирует присваивания KEY=value (crontab env, инлайновые секреты): остаётся только имя.
MASK() { sed -E 's/^([A-Za-z_][A-Za-z0-9_]*)=.*/\1=<masked>/; s/(TOKEN|SECRET|PASSWORD|KEY|PASS)=[^ ]+/\1=<masked>/g'; }
# Маскирует учётные данные в URL вида scheme://user:token@host и токены gh*/sk-*/xox* в любом выводе.
MASKURL() { sed -E 's#(://)[^/@[:space:]]+@#\1<masked>@#g; s/\b(gh[pousr]_[A-Za-z0-9]{10,}|github_pat_[A-Za-z0-9_]{10,}|sk-[A-Za-z0-9_-]{10,}|xox[abp]-[A-Za-z0-9-]{10,}|AKIA[A-Z0-9]{12,})\b/<masked-token>/g'; }
SUDO=""
if [ "$(id -u)" != "0" ] && sudo -n true 2>/dev/null; then SUDO="sudo -n"; fi
exec > >(MASKURL)   # защитная сетка: весь stdout проходит через маскировку токенов и учётных данных в URL
printf '# host: %s · collected: %s · as: %s · sudo: %s\n' "$(hostname)" "$(date -u +%FT%TZ)" "$(id -un)" "${SUDO:-no}"

S "system"
uname -srmo 2>/dev/null
grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release 2>/dev/null
uptime 2>/dev/null
echo "cpu: $(nproc 2>/dev/null) · $(free -h 2>/dev/null | awk '/^Mem/ {print "mem " $2 " used " $3}')"
df -h -x tmpfs -x devtmpfs -x overlay -x squashfs 2>/dev/null | head -8
last reboot 2>/dev/null | head -1

S "network"
ip -4 -br addr 2>/dev/null || ifconfig 2>/dev/null | grep 'inet '

S "users with shell (uid>=1000 or root)"
awk -F: '($7 ~ /(bash|zsh|sh)$/ && $3>=1000) || $1=="root" {print $1, "uid=" $3, $6}' /etc/passwd 2>/dev/null

S "sudoers"
ls -l /etc/sudoers.d 2>/dev/null
$SUDO grep -hE '^[^#].*(ALL|NOPASSWD)' /etc/sudoers /etc/sudoers.d/* 2>/dev/null

S "sshd"
{ $SUDO sshd -T 2>/dev/null | grep -Ei '^(port|permitrootlogin|passwordauthentication|pubkeyauthentication) '; } \
 || grep -hEi '^(Port|PermitRootLogin|PasswordAuthentication)\s' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/* 2>/dev/null

S "authorized keys (key comments only)"
for h in /root /home/*; do
  f="$h/.ssh/authorized_keys"
  if $SUDO test -r "$f" 2>/dev/null; then echo "[$h]"; $SUDO awk 'NF>=2 {print "  " $NF}' "$f" 2>/dev/null; fi
done

S "listening ports"
{ ss -tlnpH 2>/dev/null || netstat -tlnp 2>/dev/null; } | awk '{print $4, $NF}' | sed 's/users:((//; s/,.*//' | sort -u

S "firewall"
$SUDO ufw status 2>/dev/null | head -25
systemctl is-active fail2ban 2>/dev/null | sed 's/^/fail2ban: /'

S "systemd: failed units"
systemctl --failed --no-legend 2>/dev/null

S "systemd: enabled services (system defaults filtered)"
systemctl list-unit-files --type=service --state=enabled --no-legend 2>/dev/null | awk '{print $1}' \
 | grep -vE '^(systemd-|getty@|dbus|cron|rsyslog|ssh|snapd|apparmor|networkd|cloud-|ufw|unattended|apt-|e2scrub|fstrim|logrotate|man-db|motd|dpkg|update-notifier|multipath|open-vm|qemu-guest|console-|lvm2|blk-|finalrd|setvtrgb|keyboard|secureboot|pollinate|thermald|ModemManager|polkit|udisks|rtkit|networkd-dispatcher|irqbalance|chrony|ntp|acpid|accounts-|autovt|serial-getty|plymouth|grub|fwupd|iscsi|lxd|open-iscsi|rpcbind|sysstat|uuidd|wpa_|xfs|zfs|containerd|docker|nginx|postgresql|redis|mysql|mariadb|php)'
echo "--- stack services:"; systemctl list-unit-files --type=service --state=enabled --no-legend 2>/dev/null | awk '{print $1}' | grep -E '^(containerd|docker|nginx|postgresql|redis|mysql|mariadb|php|pm2|zabbix|openvpn|uptime|caddy|apache2|httpd)' 

S "systemd: timers"
systemctl list-timers --all --no-legend 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /\.timer$/) print $i, "->", $(i+1)}' | sort -u

S "cron: system"
grep -vhE '^\s*#|^\s*$' /etc/crontab 2>/dev/null | MASK
for f in /etc/cron.d/*; do [ -f "$f" ] && { echo "[$f]"; grep -vhE '^\s*#|^\s*$' "$f" | MASK; }; done 2>/dev/null
for d in /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly; do [ -d "$d" ] && echo "[$d] $(ls "$d" 2>/dev/null | tr '\n' ' ')"; done

S "cron: users"
if [ "$(id -u)" = "0" ] || [ -n "$SUDO" ]; then
  for u in $(cut -d: -f1 /etc/passwd); do
    c=$($SUDO crontab -l -u "$u" 2>/dev/null | grep -vE '^\s*#|^\s*$' | MASK)
    [ -n "$c" ] && { echo "[$u]"; echo "$c"; }
  done
else
  c=$(crontab -l 2>/dev/null | grep -vE '^\s*#|^\s*$' | MASK); [ -n "$c" ] && { echo "[$(id -un)]"; echo "$c"; }
  echo "(другие пользователи: нет sudo)"
fi

S "docker"
if command -v docker >/dev/null 2>&1; then
  D="docker"; docker ps >/dev/null 2>&1 || D="$SUDO docker"
  $D ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || echo "(docker: нет доступа без sudo)"
  echo "--- exited:"; $D ps -a --filter status=exited --format '{{.Names}}\t{{.Image}}\t{{.Status}}' 2>/dev/null | head -15
  echo "--- compose dirs:"; for c in $($D ps -q 2>/dev/null); do $D inspect --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}' "$c" 2>/dev/null; done | sort -u
else echo "(docker не установлен)"; fi

S "pm2"
for h in /root /home/*; do
  d="$h/.pm2"
  if $SUDO test -d "$d" 2>/dev/null; then
    echo "[$h]"
    $SUDO env PM2_HOME="$d" pm2 ls --no-color 2>/dev/null | grep -E '│' | grep -vE 'id\s*│' | sed 's/│/|/g' | awk -F'|' '{gsub(/^ +| +$/,"",$3); gsub(/^ +| +$/,"",$10); gsub(/^ +| +$/,"",$8); gsub(/^ +| +$/,"",$7); print "  " $3 " · " $10 " · restarts " $8 " · uptime " $7}'
    $SUDO ls "$d/pids" 2>/dev/null | sed 's/^/  pid: /'
  fi
done

S "nginx"
nginx -v 2>&1 | head -1
for f in /etc/nginx/conf.d/*.conf /etc/nginx/sites-enabled/*; do
  [ -f "$f" ] && { echo "[$f]"; grep -hE '^\s*(server_name|proxy_pass|root|listen)\s' "$f" 2>/dev/null | sed 's/^\s*//' | sort -u; }
done 2>/dev/null
grep -hE '^\s*include\s' /etc/nginx/nginx.conf 2>/dev/null | sed 's/^/include: /'

S "tls"
$SUDO certbot certificates 2>/dev/null | grep -E 'Certificate Name|Domains|Expiry' | sed 's/^\s*//'
ls /etc/letsencrypt/live 2>/dev/null | grep -v README | sed 's/^/live: /'

S "databases (processes)"
for p in postgres mysqld mariadbd redis-server mongod clickhouse-server; do pgrep -x "$p" >/dev/null 2>&1 && echo "$p: running"; done
ls /var/lib/postgresql 2>/dev/null | sed 's/^/postgres cluster: /'

S "backups (heuristic)"
grep -rlsE 'pg_dump|mysqldump|restic|borg|rsync|rclone|s3cmd|aws s3' /etc/cron* /usr/local/bin /root /home/*/ 2>/dev/null | grep -vE 'node_modules|\.git/|\.cache' | head -15
$SUDO ls /root/backup* /var/backups 2>/dev/null | head -10

S "updates"
head -3 /var/lib/update-notifier/updates-available 2>/dev/null
grep -h 'Unattended-Upgrade "' /etc/apt/apt.conf.d/20auto-upgrades 2>/dev/null
[ -f /var/run/reboot-required ] && echo "reboot-required: yes"

S "runtimes"
for c in node npm python3 php docker pm2 git psql; do command -v "$c" >/dev/null 2>&1 && echo "$c $($c --version 2>&1 | head -1)"; done
command -v nginx >/dev/null 2>&1 && echo "nginx $(nginx -v 2>&1 | head -1)"

S "app dirs and git state"
ls -d /var/www/* /opt/* /srv/* 2>/dev/null
for d in /var/www/* /opt/* /srv/* /home/*/apps/* /home/*/*/; do
  if $SUDO test -d "$d/.git" 2>/dev/null; then
    echo "$d: $($SUDO git -c safe.directory='*' -C "$d" log -1 --format='%ad %h' --date=short 2>/dev/null) · branch $($SUDO git -c safe.directory='*' -C "$d" rev-parse --abbrev-ref HEAD 2>/dev/null) · remote $($SUDO git -c safe.directory='*' -C "$d" remote get-url origin 2>/dev/null | sed -E 's#(https://|git@)github.com[:/]##; s#\.git$##')"
  fi
done 2>/dev/null

S "env files (key names only, never values)"
for f in /var/www/*/.env /var/www/*/.env.production /opt/*/.env /home/*/*/.env /root/*/.env /srv/*/.env; do
  if $SUDO test -r "$f" 2>/dev/null; then echo "[$f]"; $SUDO grep -oE '^[A-Za-z_][A-Za-z0-9_]*=' "$f" 2>/dev/null | tr -d '=' | tr '\n' ' '; echo; fi
done

S "recent logins"
last -n 12 -w 2>/dev/null | grep -vE '^(reboot|wtmp|$)' | awk '{print $1, $3, $4, $5, $6, $7}' | head -12

printf '\n-- end --\n'
sleep 0.2
