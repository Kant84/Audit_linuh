#!/bin/bash

#===============================================================================
# Linux Server Full Audit Script
# Описание: Полный аудит системы и сервисов Linux-сервера
# Поддержка: Ubuntu, Debian, CentOS, RHEL, Fedora, AlmaLinux, Rocky Linux
#===============================================================================

set -o pipefail

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Переменные
SCRIPT_VERSION="2.0"
REPORT_DATE=$(date '+%Y-%m-%d %H:%M:%S')
HOSTNAME=$(hostname)
OUTPUT_FILE="/tmp/server_audit_${HOSTNAME}_$(date +%Y%m%d_%H%M%S).txt"

#===============================================================================
# Вспомогательные функции
#===============================================================================

print_header() {
    echo -e "\n${WHITE}══════════════════════════════════════════════════════════════════════════════${NC}"
    echo -e "${WHITE}  $1${NC}"
    echo -e "${WHITE}══════════════════════════════════════════════════════════════════════════════${NC}"
}

print_subheader() {
    echo -e "\n${CYAN}─── $1 ───${NC}"
}

print_ok() {
    echo -e "${GREEN}[OK]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_critical() {
    echo -e "${RED}[CRITICAL]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_value() {
    printf "  %-40s : ${BOLD}%s${NC}\n" "$1" "$2"
}

print_separator() {
    echo -e "${MAGENTA}─────────────────────────────────────────────────────────────────────────────${NC}"
}

get_os_info() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        echo "$NAME $VERSION"
    elif [ -f /etc/redhat-release ]; then
        cat /etc/redhat-release
    elif [ -f /etc/debian_version ]; then
        echo "Debian $(cat /etc/debian_version)"
    else
        uname -o
    fi
}

get_os_family() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        echo "$ID"
    elif [ -f /etc/redhat-release ]; then
        echo "rhel"
    elif [ -f /etc/debian_version ]; then
        echo "debian"
    else
        echo "unknown"
    fi
}

#===============================================================================
# ГЛАВНЫЙ ЗАГОЛОВОК ОТЧЕТА
#===============================================================================

clear
echo -e "${WHITE}"
cat << "EOF"
    __    _ __________  __________  ___    __  ____________  ___    ________
   / /   (_) __/ __/ / / /_  __/ / / / |  / /  /_  __/ __ \/   |  /  _/ /
  / /   / / /_/ / / / / / / / /_/ /| | / /    / / / / / / /| |   / // /
 / /___/ / __/ /___/ /_/ / / / __  / | |/ /    / / / /_/ / ___ |_/ // /___
/_____/_/_/  \____/\____/ /_/_/ /_/  |___/    /_/  \____/_/  |_/___/_____/
EOF
echo -e "${NC}"

print_separator
echo -e "${BOLD}  Название: ${NC}Linux Server Full Audit"
echo -e "${BOLD}  Версия:   ${NC}$SCRIPT_VERSION"
echo -e "${BOLD}  Дата:     ${NC}$REPORT_DATE"
echo -e "${BOLD}  Сервер:   ${NC}$HOSTNAME"
echo -e "${BOLD}  Отчет:    ${NC}$OUTPUT_FILE"
print_separator

# Начинаем запись в файл
exec > >(tee -a "$OUTPUT_FILE")
exec 2>&1

echo ""
echo "Linux Server Full Audit Report"
echo "Generated: $REPORT_DATE"
echo "Server: $HOSTNAME"
echo "Script Version: $SCRIPT_VERSION"
echo "============================================================"

#===============================================================================
# 1. ОБЩАЯ ИНФОРМАЦИЯ О СИСТЕМЕ
#===============================================================================

print_header "1. ОБЩАЯ ИНФОРМАЦИЯ О СИСТЕМЕ"

OS_NAME=$(get_os_info)
OS_FAMILY=$(get_os_family)
KERNEL=$(uname -r)
ARCH=$(uname -m)
UPTIME=$(uptime -p 2>/dev/null || uptime)
UPTIME_SINCE=$(uptime -s 2>/dev/null || echo "N/A")
DATE_NOW=$(date)
TZ=$(timedatectl show --property=Timezone --value 2>/dev/null || cat /etc/timezone 2>/dev/null || echo "N/A")
LOCALE=$(echo $LANG)

print_value "Операционная система" "$OS_NAME"
print_value "Семейство ОС" "$OS_FAMILY"
print_value "Версия ядра" "$KERNEL"
print_value "Архитектура" "$ARCH"
print_value "Hostname" "$HOSTNAME"
print_value "FQDN" "$(hostname -f 2>/dev/null || echo 'N/A')"
print_value "Текущее время" "$DATE_NOW"
print_value "Часовой пояс" "$TZ"
print_value "Локаль" "$LOCALE"
print_value "Uptime" "$UPTIME"
print_value "Запущен с" "$UPTIME_SINCE"

# Информация о виртуализации
print_subheader "Виртуализация"
if command -v systemd-detect-virt &>/dev/null; then
    VIRT=$(systemd-detect-virt 2>/dev/null || echo "unknown")
    VIRT_TYPE="Physical"
    [ "$VIRT" != "none" ] && VIRT_TYPE="Virtual ($VIRT)"
    print_value "Тип системы" "$VIRT_TYPE"
else
    # Fallback метод
    if [ -d /proc/vz ] && [ ! -d /proc/bc ]; then
        print_value "Тип системы" "Virtual (OpenVZ)"
    elif grep -q "hypervisor" /proc/cpuinfo 2>/dev/null; then
        HYPERVISOR=$(dmidecode -s system-product-name 2>/dev/null || echo "Unknown Virtual")
        print_value "Тип системы" "Virtual ($HYPERVISOR)"
    else
        print_value "Тип системы" "Physical"
    fi
fi

# Cloud provider detection
print_subheader "Cloud-провайдер"
CLOUD="Не определено"
if [ -f /sys/class/dmi/id/product_name ]; then
    PRODUCT_NAME=$(cat /sys/class/dmi/id/product_name 2>/dev/null)
    case "$PRODUCT_NAME" in
        *Amazon*|*AWS*) CLOUD="AWS ($PRODUCT_NAME)" ;;
        *Google*|*GCE*) CLOUD="Google Cloud ($PRODUCT_NAME)" ;;
        *Azure*) CLOUD="Microsoft Azure ($PRODUCT_NAME)" ;;
        *DigitalOcean*) CLOUD="DigitalOcean ($PRODUCT_NAME)" ;;
        *Hetzner*) CLOUD="Hetzner ($PRODUCT_NAME)" ;;
        *VMware*) CLOUD="VMware ($PRODUCT_NAME)" ;;
        *VirtualBox*) CLOUD="VirtualBox ($PRODUCT_NAME)" ;;
        *KVM*) CLOUD="KVM Virtualization" ;;
        *OpenStack*) CLOUD="OpenStack ($PRODUCT_NAME)" ;;
    esac
fi
if [ -f /etc/oracle-cloud-agent/config.json ]; then
    CLOUD="Oracle Cloud"
fi
if curl -s --max-time 2 http://169.254.169.254/latest/meta-data/ &>/dev/null; then
    CLOUD="AWS (IMDS доступен)"
fi
print_value "Cloud провайдер" "$CLOUD"

#===============================================================================
# 2. АППАРАТНЫЕ РЕСУРСЫ
#===============================================================================

print_header "2. АППАРАТНЫЕ РЕСУРСЫ"

# CPU
print_subheader "Процессор"
CPU_MODEL=$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs || echo "N/A")
CPU_CORES=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo "N/A")
CPU_THREADS=$(grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo "N/A")
CPU_FREQ=$(grep -m1 'cpu MHz' /proc/cpuinfo 2>/dev/null | awk '{printf "%.2f GHz", $4/1000}' || echo "N/A")
CPU_ARCH=$(uname -m)
CPU_LOAD=$(cat /proc/loadavg 2>/dev/null | awk '{print $1 ", "$2 ", "$3}')

echo "  Модель CPU:    $CPU_MODEL"
print_value "Кол-во ядер" "$CPU_CORES"
print_value "Кол-во потоков" "$CPU_THREADS"
print_value "Частота" "$CPU_FREQ"
print_value "Архитектура" "$CPU_ARCH"
print_value "Load Average (1/5/15)" "$CPU_LOAD"

# CPU Usage
CPU_USAGE=$(top -bn1 2>/dev/null | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
[ -z "$CPU_USAGE" ] && CPU_USAGE=$(awk '{u=$2+$4; t=$2+$4+$5; if (t==0) print 0; else print 100*u/t}' <(grep 'cpu ' /proc/stat) 2>/dev/null)
CPU_USAGE_FMT="${CPU_USAGE}%"
if (( $(echo "$CPU_USAGE > 80" | bc -l 2>/dev/null || echo "0") )); then
    print_critical "Текущая загрузка CPU: $CPU_USAGE_FMT"
elif (( $(echo "$CPU_USAGE > 50" | bc -l 2>/dev/null || echo "0") )); then
    print_warn "Текущая загрузка CPU: $CPU_USAGE_FMT"
else
    print_ok "Текущая загрузка CPU: $CPU_USAGE_FMT"
fi

# RAM
print_subheader "Оперативная память"
if command -v free &>/dev/null; then
    MEM_TOTAL=$(free -h 2>/dev/null | awk '/^Mem:/{print $2}')
    MEM_USED=$(free -h 2>/dev/null | awk '/^Mem:/{print $3}')
    MEM_FREE=$(free -h 2>/dev/null | awk '/^Mem:/{print $4}')
    MEM_AVAILABLE=$(free -h 2>/dev/null | awk '/^Mem:/{print $7}')
    MEM_BUFFERS=$(free -h 2>/dev/null | awk '/^Mem:/{print $6}')
    MEM_PCT=$(free 2>/dev/null | awk '/^Mem:/{printf "%.1f", $3/$2 * 100.0}')
    
    print_value "Всего RAM" "$MEM_TOTAL"
    print_value "Использовано" "$MEM_USED"
    print_value "Свободно" "$MEM_FREE"
    print_value "Доступно" "$MEM_AVAILABLE"
    print_value "Buffers/Cache" "$MEM_BUFFERS"
    
    if (( $(echo "$MEM_PCT > 90" | bc -l 2>/dev/null || echo "0") )); then
        print_critical "Загрузка RAM: ${MEM_PCT}%"
    elif (( $(echo "$MEM_PCT > 75" | bc -l 2>/dev/null || echo "0") )); then
        print_warn "Загрузка RAM: ${MEM_PCT}%"
    else
        print_ok "Загрузка RAM: ${MEM_PCT}%"
    fi
else
    print_info "free не доступен"
fi

# Swap
print_subheader "Swap"
SWAP_TOTAL=$(free -h 2>/dev/null | awk '/^Swap:/{print $2}')
SWAP_USED=$(free -h 2>/dev/null | awk '/^Swap:/{print $3}')
SWAP_FREE=$(free -h 2>/dev/null | awk '/^Swap:/{print $4}')

print_value "Всего Swap" "$SWAP_TOTAL"
print_value "Использовано" "$SWAP_USED"
print_value "Свободно" "$SWAP_FREE"

if [ "$SWAP_USED" != "0B" ] && [ -n "$SWAP_USED" ]; then
    print_warn "Swap используется ($SWAP_USED) - возможно нехватка RAM"
else
    print_ok "Swap не используется"
fi

# Disk
print_subheader "Дисковое пространство"
df -hT -x tmpfs -x devtmpfs -x squashfs 2>/dev/null | while read fs type size used avail pct mount; do
    if [ "$fs" != "Filesystem" ]; then
        PCT_NUM=$(echo "$pct" | tr -d '%')
        if [ "$PCT_NUM" -gt 90 ] 2>/dev/null; then
            echo -e "  ${RED}$mount${NC} (${type}): ${used}/${size} (${pct})"
        elif [ "$PCT_NUM" -gt 75 ] 2>/dev/null; then
            echo -e "  ${YELLOW}$mount${NC} (${type}): ${used}/${size} (${pct})"
        else
            echo -e "  ${GREEN}$mount${NC} (${type}): ${used}/${size} (${pct})"
        fi
    fi
done

# Disk I/O
print_subheader "Дисковая активность (I/O)"
if command -v iostat &>/dev/null; then
    iostat -x 1 2 2>/dev/null | tail -n +4 | head -20 || echo "  iostat данные недоступны"
else
    print_info "iostat не установлен. Установите sysstat для мониторинга I/O"
fi

# Inodes
print_subheader "Использование inode"
df -i 2>/dev/null | grep -v '^Filesystem' | while read fs inodes iused iavail ipct mount; do
    IPCT_NUM=$(echo "$ipct" | tr -d '%')
    if [ "$IPCT_NUM" -gt 90 ] 2>/dev/null; then
        echo -e "  ${RED}$mount${NC}: $iused/$inodes inode (${ipct})"
    elif [ "$IPCT_NUM" -gt 75 ] 2>/dev/null; then
        echo -e "  ${YELLOW}$mount${NC}: $iused/$inodes inode (${ipct})"
    else
        echo -e "  ${GREEN}$mount${NC}: $iused/$inodes inode (${ipct})"
    fi
done

#===============================================================================
# 3. СЕТЕВЫЕ НАСТРОЙКИ
#===============================================================================

print_header "3. СЕТЕВЫЕ НАСТРОЙКИ"

# IP адреса
print_subheader "IP-адреса"
ip -4 addr show 2>/dev/null | grep -E '(^[0-9]|inet )' | while read line; do
    if echo "$line" | grep -q '^[0-9]'; then
        IFACE=$(echo "$line" | awk '{print $2}' | tr -d ':')
        STATE=$(echo "$line" | grep -o 'state [A-Z]*' | awk '{print $2}')
        echo "  Интерфейс: $IFACE (state: $STATE)"
    else
        IP=$(echo "$line" | awk '{print $2}')
        echo "    IP: $IP"
    fi
done

# Default Gateway
print_subheader "Шлюз по умолчанию"
GATEWAY=$(ip route 2>/dev/null | grep default | awk '{print $3}' | head -1)
GATEWAY_IFACE=$(ip route 2>/dev/null | grep default | awk '{print $5}' | head -1)
print_value "Gateway IP" "${GATEWAY:-N/A}"
print_value "Через интерфейс" "${GATEWAY_IFACE:-N/A}"

# DNS
print_subheader "DNS-серверы"
if [ -f /etc/resolv.conf ]; then
    grep '^nameserver' /etc/resolv.conf 2>/dev/null | awk '{print "  " $2}'
else
    echo "  DNS не настроены"
fi

# Маршрутизация
print_subheader "Таблица маршрутизации"
ip route 2>/dev/null | head -10

# Открытые порты
print_subheader "Открытые порты (слушающие сокеты)"
ss -tlnp 2>/dev/null || netstat -tlnp 2>/dev/null || echo "  ss/netstat не доступны"

# Established соединения
print_subheader "Активные соединения (established)"
CONN_COUNT=$(ss -s 2>/dev/null | grep 'estab' | awk '{print $2}' || netstat -an 2>/dev/null | grep ESTABLISHED | wc -l)
print_value "TCP established" "${CONN_COUNT:-0}"

# Firewall
print_subheader "Firewall (iptables)"
if command -v iptables &>/dev/null; then
    IPTABLES_RULES=$(iptables -L 2>/dev/null | grep -c '^ACCEPT\|^DROP\|^REJECT' || echo "0")
    print_value "Кол-во правил" "$IPTABLES_RULES"
    echo "  Правила INPUT:"
    iptables -L INPUT -n 2>/dev/null | grep -v '^Chain\|^target' | head -10
    if command -v ip6tables &>/dev/null; then
        print_subheader "Firewall IPv6 (ip6tables)"
        ip6tables -L 2>/dev/null | head -5
    fi
else
    print_warn "iptables не доступен"
fi

# firewalld
if command -v firewall-cmd &>/dev/null; then
    print_subheader "Firewall (firewalld)"
    firewall-cmd --state 2>/dev/null && \
        firewall-cmd --get-active-zones 2>/dev/null && \
        firewall-cmd --list-all 2>/dev/null | head -15
fi

# UFW
if command -v ufw &>/dev/null; then
    print_subheader "Firewall (UFW)"
    UFW_STATUS=$(ufw status 2>/dev/null | head -1)
    print_value "UFW статус" "$UFW_STATUS"
    ufw status numbered 2>/dev/null | tail -n +4
fi

#===============================================================================
# 4. ПОЛЬЗОВАТЕЛИ И БЕЗОПАСНОСТЬ
#===============================================================================

print_header "4. ПОЛЬЗОВАТЕЛИ И БЕЗОПАСНОСТЬ"

# Пользователи
print_subheader "Системные пользователи"
TOTAL_USERS=$(grep -c '/bin/bash\|/bin/sh\|/bin/zsh' /etc/passwd 2>/dev/null)
print_value "Пользователей с shell" "${TOTAL_USERS:-0}"

# Users with UID 0
print_subheader "Пользователи с UID=0 (root)"
UID0_USERS=$(awk -F: '$3 == 0 {print $1}' /etc/passwd 2>/dev/null)
for user in $UID0_USERS; do
    if [ "$user" != "root" ]; then
        print_critical "  Нестандартный root: $user"
    else
        print_value "  Root-пользователь" "$user"
    fi
done

# Sudoers
print_subheader "Sudo-доступ"
if [ -f /etc/sudoers ]; then
    SUDO_USERS=$(grep -v '^#\|^$\|^Defaults' /etc/sudoers 2>/dev/null | grep -c 'ALL')
    print_value "Правил в sudoers" "${SUDO_USERS:-0}"
fi
if [ -d /etc/sudoers.d ]; then
    SUDOERS_D=$(ls /etc/sudoers.d/ 2>/dev/null | wc -l)
    print_value "Файлов в sudoers.d" "$SUDOERS_D"
    ls -la /etc/sudoers.d/ 2>/dev/null
fi

# Last logins
print_subheader "Последние входы"
last -a 2>/dev/null | head -10 || echo "  Нет данных"

# Failed logins
print_subheader "Неудачные попытки входа"
if command -v lastb &>/dev/null; then
    FAILED_COUNT=$(lastb 2>/dev/null | grep -v '^$\|^btmp' | wc -l)
    print_value "Кол-во неудачных попыток" "$FAILED_COUNT"
    lastb 2>/dev/null | head -5
else
    if [ -f /var/log/auth.log ]; then
        grep "Failed password" /var/log/auth.log 2>/dev/null | tail -5
    elif [ -f /var/log/secure ]; then
        grep "Failed password" /var/log/secure 2>/dev/null | tail -5
    fi
fi

# SELinux/AppArmor
print_subheader "MAC (Mandatory Access Control)"
if command -v getenforce &>/dev/null; then
    SELINUX=$(getenforce 2>/dev/null)
    print_value "SELinux" "$SELINUX"
    if [ "$SELINUX" == "Disabled" ]; then
        print_warn "SELinux отключен"
    elif [ "$SELINUX" == "Permissive" ]; then
        print_warn "SELinux в режиме Permissive (логирование без блокировки)"
    else
        print_ok "SELinux включен (Enforcing)"
    fi
fi

if command -v aa-status &>/dev/null; then
    APPARMOR=$(aa-status 2>/dev/null | head -3)
    print_value "AppArmor" "$(echo "$APPARMOR" | head -1)"
    echo "$APPARMOR"
fi

#===============================================================================
# 5. ЗАПУЩЕННЫЕ СЕРВИСЫ И ПРОЦЕССЫ
#===============================================================================

print_header "5. ЗАПУЩЕННЫЕ СЕРВИСЫ И ПРОЦЕССЫ"

# Systemd services
print_subheader "Сервисы systemd"
if command -v systemctl &>/dev/null; then
    FAILED_SERVICES=$(systemctl --failed --no-pager 2>/dev/null | grep -c 'failed' || echo "0")
    ACTIVE_SERVICES=$(systemctl list-units --type=service --state=running --no-pager 2>/dev/null | grep -c '.service' || echo "0")
    TOTAL_SERVICES=$(systemctl list-units --type=service --no-pager 2>/dev/null | grep -c '.service' || echo "0")
    
    print_value "Активных сервисов" "$ACTIVE_SERVICES"
    print_value "Всего загруженных" "$TOTAL_SERVICES"
    
    if [ "$FAILED_SERVICES" != "0" ]; then
        print_critical "Сервисов со статусом failed: $FAILED_SERVICES"
        systemctl --failed --no-pager 2>/dev/null
    else
        print_ok "Все сервисы работают корректно"
    fi
    
    # Критичные сервисы
    print_subheader "Критичные сервисы"
    CRITICAL_SERVICES="sshd ssh crond cron nginx apache2 httpd mysql mariadb postgresql docker firewalld ufail2ban"
    for svc in $CRITICAL_SERVICES; do
        STATUS=$(systemctl is-active $svc 2>/dev/null)
        ENABLED=$(systemctl is-enabled $svc 2>/dev/null)
        if [ -n "$STATUS" ] && [ "$STATUS" != "unknown" ]; then
            if [ "$STATUS" == "active" ]; then
                echo -e "  ${GREEN}$svc${NC}: $STATUS (enabled: $ENABLED)"
            else
                echo -e "  ${YELLOW}$svc${NC}: $STATUS (enabled: $ENABLED)"
            fi
        fi
    done
else
    print_info "systemctl не доступен"
fi

# Top processes by CPU
print_subheader "Топ-10 процессов по CPU"
ps aux --sort=-%cpu 2>/dev/null | head -11

# Top processes by Memory
print_subheader "Топ-10 процессов по Memory"
ps aux --sort=-%mem 2>/dev/null | head -11

# Zombie processes
print_subheader "Zombie-процессы"
ZOMBIES=$(ps aux 2>/dev/null | grep -c '<defunct>' || echo "0")
if [ "$ZOMBIES" -gt 0 ]; then
    print_warn "Найдено zombie-процессов: $ZOMBIES"
    ps aux 2>/dev/null | grep '<defunct>'
else
    print_ok "Zombie-процессы отсутствуют"
fi

#===============================================================================
# 6. SSH КОНФИГУРАЦИЯ
#===============================================================================

print_header "6. SSH КОНФИГУРАЦИЯ"

SSH_CONFIG="/etc/ssh/sshd_config"
if [ -f "$SSH_CONFIG" ]; then
    print_subheader "Параметры безопасности SSH"
    
    SSH_PORT=$(grep -i '^Port ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    [ -z "$SSH_PORT" ] && SSH_PORT="22 (default)"
    print_value "Порт" "$SSH_PORT"
    
    ROOT_LOGIN=$(grep -i '^PermitRootLogin ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    [ -z "$ROOT_LOGIN" ] && ROOT_LOGIN="yes (default - небезопасно)"
    if echo "$ROOT_LOGIN" | grep -qi 'yes\|prohibit-password\|without-password'; then
        print_warn "Root login: $ROOT_LOGIN"
    else
        print_ok "Root login: $ROOT_LOGIN"
    fi
    
    PASS_AUTH=$(grep -i '^PasswordAuthentication ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    [ -z "$PASS_AUTH" ] && PASS_AUTH="yes (default)"
    if echo "$PASS_AUTH" | grep -qi 'yes'; then
        print_warn "Password Authentication: $PASS_AUTH"
    else
        print_ok "Password Authentication: $PASS_AUTH (ключевая аутентификация)"
    fi
    
    PUBKEY_AUTH=$(grep -i '^PubkeyAuthentication ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    [ -z "$PUBKEY_AUTH" ] && PUBKEY_AUTH="yes (default)"
    print_value "Pubkey Authentication" "$PUBKEY_AUTH"
    
    MAX_AUTH_TRIES=$(grep -i '^MaxAuthTries ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    [ -z "$MAX_AUTH_TRIES" ] && MAX_AUTH_TRIES="6 (default)"
    print_value "MaxAuthTries" "$MAX_AUTH_TRIES"
    
    CLIENT_ALIVE=$(grep -i '^ClientAliveInterval ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    print_value "ClientAliveInterval" "${CLIENT_ALIVE:-N/A}"
else
    print_warn "SSH конфигурация не найдена"
fi

# SSH keys
print_subheader "SSH-ключи (авторизованные)"
for user_home in /home/* /root; do
    if [ -f "$user_home/.ssh/authorized_keys" ]; then
        USER=$(basename "$user_home")
        KEY_COUNT=$(grep -c '^ssh-' "$user_home/.ssh/authorized_keys" 2>/dev/null || echo "0")
        echo "  $USER: $KEY_COUNT ключей"
    fi
done

#===============================================================================
# 7. ОБНОВЛЕНИЯ И ПАКЕТЫ
#===============================================================================

print_header "7. ОБНОВЛЕНИЯ И ПАКЕТЫ"

OS_FAMILY=$(get_os_family)

if [ "$OS_FAMILY" == "ubuntu" ] || [ "$OS_FAMILY" == "debian" ]; then
    if command -v apt &>/dev/null; then
        print_subheader "Доступные обновления (apt)"
        apt list --upgradable 2>/dev/null | grep -v "Listing" | wc -l | xargs -I {} echo "  Доступно обновлений: {}"
        
        print_subheader "Критические обновления безопасности"
        apt-get -s upgrade 2>/dev/null | grep -i security | head -10 || echo "  Нет данных"
        
        # Security updates count
        SEC_UPDATES=$(apt-get -s upgrade 2>/dev/null | grep -ci security || echo "0")
        if [ "$SEC_UPDATES" -gt 0 ]; then
            print_critical "Доступно security-обновлений: $SEC_UPDATES"
        else
            print_ok "Security-обновления не требуются"
        fi
    fi
elif [ "$OS_FAMILY" == "centos" ] || [ "$OS_FAMILY" == "rhel" ] || [ "$OS_FAMILY" == "fedora" ] || [ "$OS_FAMILY" == "almalinux" ] || [ "$OS_FAMILY" == "rocky" ]; then
    if command -v yum &>/dev/null; then
        print_subheader "Доступные обновления (yum)"
        yum check-update --security 2>/dev/null | grep -c '^[a-zA-Z]' || echo "  Нет данных"
    fi
    if command -v dnf &>/dev/null; then
        print_subheader "Доступные обновления (dnf)"
        dnf check-update --security 2>/dev/null | grep -c '^[a-zA-Z]' || echo "  Нет данных"
    fi
fi

# Kernel version check
print_subheader "Версия ядра"
RUNNING_KERNEL=$(uname -r)
if [ "$OS_FAMILY" == "ubuntu" ] || [ "$OS_FAMILY" == "debian" ]; then
    LATEST_KERNEL=$(dpkg -l 2>/dev/null | grep linux-image | sort -V | tail -1 | awk '{print $3}')
    print_value "Текущее ядро" "$RUNNING_KERNEL"
    print_value "Установленное последнее" "${LATEST_KERNEL:-N/A}"
    if [ -n "$LATEST_KERNEL" ] && echo "$RUNNING_KERNEL" | grep -qv "$LATEST_KERNEL"; then
        print_warn "Требуется перезагрузка для нового ядра"
    else
        print_ok "Ядро актуально"
    fi
fi

# Reboot required
print_subheader "Проверка необходимости перезагрузки"
if [ -f /var/run/reboot-required ]; then
    print_critical "Требуется перезагрузка системы!"
    [ -f /var/run/reboot-required.pkgs ] && cat /var/run/reboot-required.pkgs 2>/dev/null
elif [ -f /usr/bin/needs-restarting ] && [ "$OS_FAMILY" != "ubuntu" ] && [ "$OS_FAMILY" != "debian" ]; then
    NEED_RESTART=$(needs-restarting -r 2>/dev/null; echo $?)
    if [ "$NEED_RESTART" == "1" ]; then
        print_critical "Требуется перезагрузка системы!"
    else
        print_ok "Перезагрузка не требуется"
    fi
else
    print_ok "Перезагрузка не требуется"
fi

#===============================================================================
# 8. ДИСКИ И ФАЙЛОВАЯ СИСТЕМА
#===============================================================================

print_header "8. ДИСКИ И ФАЙЛОВАЯ СИСТЕМА"

# Disk partitions
print_subheader "Разделы дисков"
fdisk -l 2>/dev/null | grep -E '(Disk /|/dev/.*:)' | head -20 || lsblk 2>/dev/null

# LVM
print_subheader "LVM"
if command -v pvdisplay &>/dev/null && command -v lvdisplay &>/dev/null && command -v vgdisplay &>/dev/null; then
    echo "  Physical Volumes:"
    pvdisplay 2>/dev/null | grep -E 'PV Name|VG Name|PSize' | head -10
    echo "  Volume Groups:"
    vgdisplay 2>/dev/null | grep -E 'VG Name|VG Size' | head -10
    echo "  Logical Volumes:"
    lvdisplay 2>/dev/null | grep -E 'LV Name|VG Name|LV Size' | head -10
else
    print_info "LVM не используется или не установлен"
fi

# RAID
print_subheader "RAID"
if [ -f /proc/mdstat ]; then
    cat /proc/mdstat 2>/dev/null
    mdadm --detail /dev/md* 2>/dev/null | grep -E '(/dev/md|Raid Level|Array Size|State|Active Devices)' | head -20
else
    print_info "Software RAID не обнаружен"
fi

# Filesystem mounts
print_subheader "Точки монтирования"
findmnt 2>/dev/null | head -20 || mount | head -20

# Disk errors in dmesg
print_subheader "Ошибки дисков в журнале"
dmesg 2>/dev/null | grep -iE '(error|fail|corrupt|bad)' | grep -iE '(sd|hd|nvme|disk|block)' | tail -5
if [ $? -ne 0 ]; then
    print_ok "Ошибок дисков не обнаружено"
fi

# S.M.A.R.T.
print_subheader "S.M.A.R.T. статус"
if command -v smartctl &>/dev/null; then
    for disk in $(ls /dev/sd[a-z] /dev/nvme[0-9] /dev/hd[a-z] 2>/dev/null); do
        if [ -b "$disk" ]; then
            STATUS=$(smartctl -H "$disk" 2>/dev/null | grep "SMART overall-health")
            if [ -n "$STATUS" ]; then
                if echo "$STATUS" | grep -q 'PASSED'; then
                    echo -e "  ${GREEN}$disk${NC}: $STATUS"
                else
                    echo -e "  ${RED}$disk${NC}: $STATUS"
                fi
            fi
        fi
    done
else
    print_info "smartctl не установлен. Установите smartmontools"
fi

#===============================================================================
# 9. ЛОГИ И ЖУРНАЛЫ
#===============================================================================

print_header "9. ЛОГИ И ОШИБКИ"

# System journal errors
print_subheader "Ошибки в systemd journal (последние 24 часа)"
if command -v journalctl &>/dev/null; then
    JOURNAL_ERRORS=$(journalctl --priority=err --since "24 hours ago" --no-pager -q 2>/dev/null | wc -l)
    print_value "Критических ошибок за 24ч" "${JOURNAL_ERRORS:-0}"
    if [ "$JOURNAL_ERRORS" -gt 50 ]; then
        print_critical "Высокое количество ошибок в журнале!"
    elif [ "$JOURNAL_ERRORS" -gt 10 ]; then
        print_warn "Повышенное количество ошибок в журнале"
    else
        print_ok "Количество ошибок в норме"
    fi
    journalctl --priority=err --since "24 hours ago" --no-pager -q 2>/dev/null | tail -10
else
    print_info "journalctl не доступен"
fi

# Auth logs
print_subheader "Ошибки аутентификации"
if [ -f /var/log/auth.log ]; then
    AUTH_ERRORS=$(grep -c "Failed\|error\|invalid" /var/log/auth.log 2>/dev/null)
    print_value "Ошибок в auth.log" "${AUTH_ERRORS:-0}"
elif [ -f /var/log/secure ]; then
    AUTH_ERRORS=$(grep -c "Failed\|error\|invalid" /var/log/secure 2>/dev/null)
    print_value "Ошибок в secure" "${AUTH_ERRORS:-0}"
fi

# dmesg errors
print_subheader "Ошибки ядра (dmesg)"
DMESG_ERRORS=$(dmesg 2>/dev/null | grep -ciE 'error|fail|warn|bug|critical' || echo "0")
print_value "Сообщений об ошибках" "${DMESG_ERRORS:-0}"

# Log rotation
print_subheader "Ротация логов (logrotate)"
if [ -f /etc/logrotate.conf ]; then
    if logrotate -d /etc/logrotate.conf &>/dev/null; then
        print_ok "Logrotate конфигурация корректна"
    else
        print_warn "Проблемы с конфигурацией logrotate"
    fi
    print_value "Статус" "$(logrotate -d /etc/logrotate.conf 2>&1 | head -1)"
else
    print_warn "Logrotate не настроен"
fi

#===============================================================================
# 10. DOCKER И КОНТЕЙНЕРЫ
#===============================================================================

print_header "10. DOCKER И КОНТЕЙНЕРЫ"

if command -v docker &>/dev/null; then
    print_subheader "Docker версия"
    docker version --format 'Server: {{.Server.Version}}' 2>/dev/null || docker --version
    
    print_subheader "Информация о Docker"
    docker info 2>/dev/null | grep -E '(Containers|Running|Paused|Stopped|Images|Server Version|Storage Driver|Logging Driver|Cgroup Driver|Kernel Version)'
    
    print_subheader "Запущенные контейнеры"
    RUNNING_CONTAINERS=$(docker ps -q 2>/dev/null | wc -l)
    TOTAL_CONTAINERS=$(docker ps -aq 2>/dev/null | wc -l)
    print_value "Запущено / Всего" "$RUNNING_CONTAINERS / $TOTAL_CONTAINERS"
    docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null | head -15
    
    print_subheader "Docker образы"
    docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}" 2>/dev/null | head -10
    
    print_subheader "Docker volumes"
    docker volume ls 2>/dev/null | wc -l | xargs -I {} echo "  Всего volumes: {}"
    docker volume ls 2>/dev/null | head -10
    
    print_subheader "Docker сети"
    docker network ls 2>/dev/null | head -10
    
    # Docker security
    print_subheader "Docker Security"
    if docker info 2>/dev/null | grep -q 'Security Options'; then
        docker info 2>/dev/null | grep -A5 'Security Options'
    fi
    
    # Rootless
    ROOTLESS=$(docker info 2>/dev/null | grep 'rootless' || echo "N/A")
    print_value "Rootless mode" "$ROOTLESS"
else
    print_info "Docker не установлен"
fi

# containerd
if command -v ctr &>/dev/null; then
    print_subheader "containerd"
    ctr version 2>/dev/null | head -5
    ctr containers list 2>/dev/null | head -5
fi

# Podman
if command -v podman &>/dev/null; then
    print_subheader "Podman"
    podman version 2>/dev/null | head -3
    podman ps 2>/dev/null | head -5
fi

#===============================================================================
# 11. CRON ЗАДАЧИ
#===============================================================================

print_header "11. ПЛАНИРОВЩИК ЗАДАЧ (CRON)"

# System crontab
print_subheader "Системный crontab"
if [ -f /etc/crontab ]; then
    grep -v '^#\|^$' /etc/crontab 2>/dev/null | while read line; do
        echo "  $line"
    done
fi

# Cron directories
print_subheader "Cron-задачи (каталоги)"
for cron_dir in /etc/cron.d /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly; do
    if [ -d "$cron_dir" ]; then
        COUNT=$(ls -1 "$cron_dir" 2>/dev/null | wc -l)
        print_value "$cron_dir" "$COUNT файлов"
    fi
done

# User crontabs
print_subheader "Пользовательские crontabs"
for user_crontab in /var/spool/cron/* /var/spool/cron/crontabs/*; do
    if [ -f "$user_crontab" ]; then
        USER=$(basename "$user_crontab")
        echo "  Пользователь: $USER"
        crontab -l -u "$USER" 2>/dev/null | grep -v '^#' | head -5
    fi
done

# Timer units (systemd)
if command -v systemctl &>/dev/null; then
    print_subheader "Systemd таймеры"
    systemctl list-timers --all --no-pager 2>/dev/null | head -15
fi

#===============================================================================
# 12. SSL/TLS СЕРТИФИКАТЫ
#===============================================================================

print_header "12. SSL/TLS СЕРТИФИКАТЫ"

# System certificates
print_subheader "Системные сертификаты"
if [ -d /etc/ssl/certs ]; then
    CERT_COUNT=$(find /etc/ssl/certs -type f 2>/dev/null | wc -l)
    print_value "Сертификатов в /etc/ssl/certs" "$CERT_COUNT"
fi

# Let's Encrypt
print_subheader "Let's Encrypt сертификаты"
if [ -d /etc/letsencrypt/live ]; then
    for domain_dir in /etc/letsencrypt/live/*; do
        if [ -d "$domain_dir" ]; then
            DOMAIN=$(basename "$domain_dir")
            CERT="$domain_dir/fullchain.pem"
            if [ -f "$CERT" ]; then
                EXPIRY=$(openssl x509 -enddate -noout -in "$CERT" 2>/dev/null | cut -d= -f2)
                EXPIRY_EPOCH=$(date -d "$EXPIRY" +%s 2>/dev/null)
                NOW_EPOCH=$(date +%s)
                DAYS_LEFT=$(( (EXPIRY_EPOCH - NOW_EPOCH) / 86400 ))
                
                if [ "$DAYS_LEFT" -lt 7 ]; then
                    echo -e "  ${RED}$DOMAIN${NC}: истекает через $DAYS_LEFT дней ($EXPIRY)"
                elif [ "$DAYS_LEFT" -lt 30 ]; then
                    echo -e "  ${YELLOW}$DOMAIN${NC}: истекает через $DAYS_LEFT дней ($EXPIRY)"
                else
                    echo -e "  ${GREEN}$DOMAIN${NC}: истекает через $DAYS_LEFT дней ($EXPIRY)"
                fi
            fi
        fi
    done
else
    print_info "Let's Encrypt не используется"
fi

# Custom SSL certificates
print_subheader "Пользовательские сертификаты"
find /etc/ssl /opt /var/www /usr/local -name "*.pem" -o -name "*.crt" -o -name "*.key" 2>/dev/null | head -20 | while read cert; do
    if openssl x509 -in "$cert" -noout 2>/dev/null; then
        EXPIRY=$(openssl x509 -enddate -noout -in "$cert" 2>/dev/null | cut -d= -f2)
        echo "  $cert (истекает: $EXPIRY)"
    fi
done

#===============================================================================
# 13. БЕЗОПАСНОСТЬ И УЯЗВИМОСТИ
#===============================================================================

print_header "13. БЕЗОПАСНОСТЬ И УЯЗВИМОСТИ"

# Open ports summary
print_subheader "Сводка по открытым портам"
OPEN_PORTS=$(ss -tlnp 2>/dev/null | grep LISTEN | wc -l)
print_value "Слушающих TCP портов" "${OPEN_PORTS:-0}"

# World-writable files
print_subheader "World-writable файлы (критичные директории)"
WORLD_WRITABLE=$(find /etc /bin /sbin /usr/bin /usr/sbin -xdev -type f -perm -002 2>/dev/null | wc -l)
if [ "$WORLD_WRITABLE" -gt 0 ]; then
    print_critical "World-writable файлов: $WORLD_WRITABLE"
    find /etc /bin /sbin /usr/bin /usr/sbin -xdev -type f -perm -002 2>/dev/null | head -10
else
    print_ok "Критичных world-writable файлов не обнаружено"
fi

# SUID/SGID files
print_subheader "SUID/SGID файлы"
SUID_COUNT=$(find / -xdev -perm -4000 -type f 2>/dev/null | wc -l)
SGID_COUNT=$(find / -xdev -perm -2000 -type f 2>/dev/null | wc -l)
print_value "SUID файлов" "$SUID_COUNT"
print_value "SGID файлов" "$SGID_COUNT"

# Empty passwords
print_subheader "Пользователи без пароля"
EMPTY_PASS=$(awk -F: '($2 == "" || $2 == "x" || $2 == "*") {print $1}' /etc/shadow 2>/dev/null | wc -l)
print_value "Пользователей (проверка shadow)" "${EMPTY_PASS:-N/A}"

# fail2ban
print_subheader "Fail2ban"
if command -v fail2ban-client &>/dev/null; then
    FAIL2BAN_STATUS=$(fail2ban-client status 2>/dev/null | head -5)
    print_value "Fail2ban" "установлен"
    echo "$FAIL2BAN_STATUS"
    fail2ban-client status sshd 2>/dev/null | head -10
else
    print_warn "Fail2ban не установлен - рекомендуется установить для защиты от брутфорса"
fi

# Unattended upgrades
print_subheader "Автоматические обновления"
if [ "$OS_FAMILY" == "ubuntu" ] || [ "$OS_FAMILY" == "debian" ]; then
    if dpkg -l unattended-upgrades 2>/dev/null | grep -q '^ii'; then
        if [ -f /etc/apt/apt.conf.d/20auto-upgrades ]; then
            cat /etc/apt/apt.conf.d/20auto-upgrades 2>/dev/null
        fi
        UNATTENDED_STATUS=$(systemctl is-active unattended-upgrades 2>/dev/null || echo "N/A")
        print_value "Статус unattended-upgrades" "$UNATTENDED_STATUS"
    else
        print_warn "unattended-upgrades не установлен"
    fi
elif [ "$OS_FAMILY" == "centos" ] || [ "$OS_FAMILY" == "rhel" ] || [ "$OS_FAMILY" == "fedora" ]; then
    if command -v dnf-automatic &>/dev/null || rpm -q dnf-automatic &>/dev/null; then
        print_ok "dnf-automatic установлен"
    else
        print_warn "dnf-automatic не установлен"
    fi
fi

#===============================================================================
# 14. СЕТЕВАЯ БЕЗОПАСНОСТЬ
#===============================================================================

print_header "14. СЕТЕВАЯ БЕЗОПАСНОСТЬ"

# Listening services with process info
print_subheader "Сервисы на внешних интерфейсах"
ss -tlnp 2>/dev/null | grep -v '127.0.0.1\|::1' | grep LISTEN | awk '{print $4, $6}' | while read addr proc; do
    echo "  $addr -> $proc"
done

# IP forwarding
print_subheader "IP Forwarding"
IPV4_FORWARD=$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo "N/A")
IPV6_FORWARD=$(sysctl -n net.ipv6.conf.all.forwarding 2>/dev/null || echo "N/A")
print_value "IPv4 forwarding" "$IPV4_FORWARD"
print_value "IPv6 forwarding" "$IPV6_FORWARD"
if [ "$IPV4_FORWARD" == "1" ] || [ "$IPV6_FORWARD" == "1" ]; then
    print_warn "IP forwarding включен - сервер работает как маршрутизатор"
fi

# TCP SYN cookies
print_subheader "Защита от SYN-фlood"
SYN_COOKIES=$(sysctl -n net.ipv4.tcp_syncookies 2>/dev/null || echo "N/A")
print_value "TCP SYN cookies" "$SYN_COOKIES"
if [ "$SYN_COOKIES" == "0" ]; then
    print_warn "SYN cookies отключены - уязвимость к SYN-flood"
fi

# rp_filter (anti-spoofing)
RP_FILTER=$(sysctl -n net.ipv4.conf.all.rp_filter 2>/dev/null || echo "N/A")
print_value "Reverse path filtering" "$RP_FILTER"

# Kernel parameters
print_subheader "Параметры ядра (sysctl)"
sysctl -a 2>/dev/null | grep -E '(icmp_echo_ignore|accept_redirects|accept_source_route|send_redirects)' | while read param value; do
    echo "  $param = $value"
done

#===============================================================================
# 15. BACKUP И МОНИТОРИНГ
#===============================================================================

print_header "15. BACKUP И МОНИТОРИНГ"

# Installed backup tools
print_subheader "Установленные инструменты backup"
BACKUP_TOOLS="rsync rsnapshot restic borg duplicity tar dump amanda bacula"
for tool in $BACKUP_TOOLS; do
    if command -v $tool &>/dev/null; then
        VERSION=$($tool --version 2>/dev/null | head -1 || echo "installed")
        print_value "$tool" "$VERSION"
    fi
done

# Monitoring agents
print_subheader "Агенты мониторинга"
MONITORING_AGENTS="zabbix-agent telegraf datadog-agent nagios-nrpe-server prometheus-node-exporter"
for agent in $MONITORING_AGENTS; do
    if command -v $agent &>/dev/null || systemctl is-active $agent &>/dev/null; then
        STATUS=$(systemctl is-active $agent 2>/dev/null || echo "binary found")
        if [ "$STATUS" == "active" ]; then
            print_ok "$agent: $STATUS"
        else
            print_warn "$agent: $STATUS"
        fi
    fi
done

# SNMP
if command -v snmpd &>/dev/null || [ -f /etc/snmp/snmpd.conf ]; then
    print_subheader "SNMP"
    if systemctl is-active snmpd &>/dev/null; then
        print_warn "SNMP запущен - проверьте безопасность конфигурации"
    else
        print_info "SNMP установлен но не запущен"
    fi
fi

#===============================================================================
# 16. ВРЕМЯ И СИНХРОНИЗАЦИЯ
#===============================================================================

print_header "16. ВРЕМЯ И СИНХРОНИЗАЦИЯ"

# NTP/Chrony
print_subheader "Синхронизация времени"
if command -v chronyc &>/dev/null; then
    print_ok "Chrony установлен"
    chronyc tracking 2>/dev/null | head -10
    print_subheader "NTP-серверы (chrony)"
    chronyc sources 2>/dev/null | head -10
elif command -v ntpq &>/dev/null; then
    print_ok "NTP установлен"
    ntpq -p 2>/dev/null | head -10
elif command -v timedatectl &>/dev/null; then
    TIMESYNC=$(timedatectl show --property=NTP --value 2>/dev/null)
    print_value "NTP синхронизация" "${TIMESYNC:-N/A}"
    timedatectl status 2>/dev/null
else
    print_warn "Средство синхронизации времени не обнаружено"
fi

# Hardware clock
print_subheader "Аппаратные часы"
hwclock --verbose 2>/dev/null | head -5 || timedatectl 2>/dev/null | grep "RTC time"

#===============================================================================
# 17. ЛОКАЛЬ
#===============================================================================

print_header "17. ЛОКАЛЬ И ЯЗЫК"

echo "  LANG=$LANG"
echo "  LC_ALL=$LC_ALL"
echo "  LC_CTYPE=$LC_CTYPE"
locale 2>/dev/null | head -10

#===============================================================================
# 18. ИТОГОВАЯ СВОДКА И РЕКОМЕНДАЦИИ
#===============================================================================

print_header "18. ИТОГОВАЯ СВОДКА И РЕКОМЕНДАЦИИ"

echo -e "\n${BOLD}РЕКОМЕНДАЦИИ ПО БЕЗОПАСНОСТИ:${NC}"

echo -e "\n1. ${BOLD}Немедленные действия:${NC}"
# Проверяем root SSH
if [ -f "$SSH_CONFIG" ]; then
    ROOT_LOGIN=$(grep -i '^PermitRootLogin ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    if [ -z "$ROOT_LOGIN" ] || echo "$ROOT_LOGIN" | grep -qi 'yes'; then
        echo -e "   ${RED}!${NC} Запретите вход root по SSH: PermitRootLogin no"
    fi
fi

# Проверяем пароли
if [ -f "$SSH_CONFIG" ]; then
    PASS_AUTH=$(grep -i '^PasswordAuthentication ' "$SSH_CONFIG" 2>/dev/null | awk '{print $2}')
    if [ -z "$PASS_AUTH" ] || echo "$PASS_AUTH" | grep -qi 'yes'; then
        echo -e "   ${RED}!${NC} Переключитесь на аутентификацию по ключам: PasswordAuthentication no"
    fi
fi

# Перезагрузка
if [ -f /var/run/reboot-required ]; then
    echo -e "   ${RED}!${NC} Перезагрузите сервер для применения обновлений"
fi

echo -e "\n2. ${BOLD}Рекомендуемые улучшения:${NC}"
if ! command -v fail2ban-client &>/dev/null; then
    echo -e "   ${YELLOW}!${NC} Установите fail2ban для защиты SSH"
fi
if [ -f /etc/ssh/sshd_config ] && ! grep -q '^MaxAuthTries 3' /etc/ssh/sshd_config 2>/dev/null; then
    echo -e "   ${YELLOW}!${NC} Установите MaxAuthTries 3 в sshd_config"
fi
echo -e "   ${YELLOW}!${NC} Настройте автоматические обновления безопасности"
echo -e "   ${YELLOW}!${NC} Проверьте firewall-правила регулярно"
echo -e "   ${YELLOW}!${NC} Настройте централизованный сбор логов"
echo -e "   ${YELLOW}!${NC} Регулярно проверяйте сертификаты SSL/TLS"
echo -e "   ${YELLOW}!${NC} Используйте мониторинг (Zabbix/Prometheus)"
echo -e "   ${YELLOW}!${NC} Настройте резервное копирование критичных данных"

echo -e "\n${BOLD}СТАТУС АУДИТА:${NC}"
print_ok "Аудит завершен успешно"
print_value "Дата завершения" "$(date '+%Y-%m-%d %H:%M:%S')"
print_value "Отчет сохранен" "$OUTPUT_FILE"

print_separator
echo -e "\n${GREEN}Аудит завершен. Полный отчет сохранен в: $OUTPUT_FILE${NC}\n"

#===============================================================================
# Конец скрипта
#===============================================================================
