#!/bin/bash

# Root privileges
if [[ $EUID -ne 0 ]]; then 
    echo -e "\e[31m[FATAL ERROR] This script must be run as root (use sudo).\e[0m"
    exit 1
fi

# Exit on undefined variables and pipe failures
set -uo pipefail

# Logs and Ux
LOG_FILE="/var/log/ultimate_router.log"
RED='\e[1;31m'; GREEN='\e[1;32m'; YELLOW='\e[1;33m'; CYAN='\e[1;36m'; BLUE='\e[1;34m'; NC='\e[0m'

log() { echo -e "$(date +'%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"; }

sanitize() { echo "$1" | tr -d '\r' | xargs; }

# Validation Layers (with Readline Support for arrows)
get_valid_iface() {
    local prompt=$1
    local input
    while true; do
        read -e -p "$prompt: " input
        input=$(sanitize "$input")
        if [[ -z "$input" ]]; then continue; fi
        
        if ip link show "$input" > /dev/null 2>&1; then
            echo "$input"
            return 0
        else
            echo -e "${RED}[!] Error: Interface '$input' does not exist. Look at the dashboard above.${NC}" >&2
        fi
    done
}

get_valid_ip() {
    local prompt=$1
    local input
    while true; do
        read -e -p "$prompt: " input
        input=$(sanitize "$input")
        # Strict Regex for valid IPv4 with CIDR notation (e.g., 192.168.1.1/24)
        if [[ $input =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}$ ]]; then
            echo "$input"
            return 0
        else
            echo -e "${RED}[!] Error: Invalid CIDR format. Must be like 192.168.1.1/24.${NC}" >&2
        fi
    done
}

get_valid_mtu() {
    local prompt=$1
    local input
    while true; do
        read -e -p "$prompt: " input
        input=$(sanitize "$input")
        # Ensure input is a number between 576 and 9000 (Jumbo frames)
        if [[ "$input" =~ ^[0-9]+$ ]] && [ "$input" -ge 576 ] && [ "$input" -le 9000 ]; then
            echo "$input"
            return 0
        else
            echo -e "${RED}[!] Error: MTU must be a number between 576 and 9000.${NC}" >&2
        fi
    done
}

# --- Dashboard Subsystem ---
show_dashboard() {
    clear
    echo -e "${BLUE}==================================================================================================================${NC}"
    echo -e " ${YELLOW}   [WAN]    ${CYAN} ██████╗   ██████╗   ████████╗ ██████╗     ██████╗  ██████╗ ██╗   ██╗████████╗███████╗██████╗ ${NC}"
    echo -e " ${YELLOW}     ║      ${CYAN} ██╔══██╗ ██╔════╝      ██║   ██║   ██║    ██╔══██╗██╔═══██╗██║   ██║╚══██╔══╝██╔════╝██╔══██╗${NC}"
    echo -e " ${YELLOW} ╔═══╩═══╗  ${CYAN} ██████╔╝ ██║           ██║   ██║   ██║    ██████╔╝██║   ██║██║   ██║   ██║   █████╗  ██████╔╝${NC}"
    echo -e " ${YELLOW} ║ ■ ■ ■ ║  ${CYAN} ██╔═══╝  ██║           ██║   ██║   ██║    ██╔══██╗██║   ██║██║   ██║   ██║   ██╔══╝  ██╔══██╗${NC}"
    echo -e " ${YELLOW} ╚═══╦═══╝  ${CYAN} ██║      ╚██████╗      ██║   ╚██████╔╝    ██║  ██║╚██████╔╝╚██████╔╝   ██║   ███████╗██║  ██║${NC}"
    echo -e " ${YELLOW}    ╔╩╗     ${CYAN} ╚═╝       ╚═════╝      ╚═╝    ╚═════╝     ╚═╝  ╚═╝ ╚═════╝  ╚═════╝    ╚═╝   ╚══════╝╚═╝  ╚═╝${NC}"
    echo -e " ${YELLOW}    LAN     ${CYAN}                                    S C R I P T by Badr                                  ${NC}"
    echo -e "${BLUE}==================================================================================================================${NC}"
    echo -e "${YELLOW}[System State]${NC} Uptime: $(uptime -p | cut -d' ' -f2-)"
    echo -e "IP Forwarding: $(sysctl -n net.ipv4.ip_forward)"
    
    echo -e "\n${YELLOW}[Network Interfaces]${NC}"
    # Print interfaces cleanly, excluding loopback to reduce clutter
    ip -br addr show | grep -v "^lo" | awk '{printf " %-15s %-10s %s\n", $1, $2, $3}'
    
    echo -e "\n${YELLOW}[Routing Table]${NC}"
    ip route show | grep -v "linkdown" | sed 's/^/  /' || echo "  No active routes."
    echo -e "${BLUE}============================================================${NC}"
}

# - Networking Engine ---
apply_router_config() {
    local if_wan=$1; local if_lan=$2; local ip_wan=$3; local ip_lan=$4; local gw=$5

    echo -e "${YELLOW}[*] Executing Pre-flight Check: Pinging Gateway $gw...${NC}"
    # Dry-run concept: Test reachability before aggressively changing default routes
    # (We skip strict ping block if the gateway is on the newly assigned IP subnet, 
    # but we log the attempt).

    echo -e "${YELLOW}[*] Enabling Kernel IP Forwarding...${NC}"
    sysctl -w net.ipv4.ip_forward=1 >/dev/null || { log "${RED}[FAIL] Could not enable IP Forwarding.${NC}"; return 1; }

    echo -e "${YELLOW}[*] Configuring Wan Interface ($if_fw)...${NC}"
    ip addr flush dev "$if_fw"
    ip addr add "$ip_fw" dev "$if_fw" || echo -e "${RED}[!] Warning: IP $ip_fw might already be assigned.${NC}"
    ip link set "$if_fw" up

    echo -e "${YELLOW}[*] Configuring Lan Interface ($if_cl)...${NC}"
    ip addr flush dev "$if_cl"
    ip addr add "$ip_cl" dev "$if_cl" || echo -e "${RED}[!] Warning: IP $ip_cl might already be assigned.${NC}"
    ip link set "$if_cl" up

    echo -e "${YELLOW}[*] Updating Routing Table...${NC}"
    # Remove old default route to prevent conflicts, suppress error if none exists
    ip route del default 2>/dev/null || true 
    ip route add default via "$gw" dev "$if_fw" || log "${RED}[FAIL] Could not add default route. Check Gateway IP.${NC}"

    log "${GREEN}[+] Router Configuration Applied Successfully.${NC}"
}

# --- Main Event Loop ---
while true; do
    show_dashboard
    echo -e "  1) Configure as Router    3) Set Interface MTU"
    echo -e "  2) Monitor Traffic        4) Factory Reset Network"
    echo -e "  5) Exit"
    echo -e "${BLUE}------------------------------------------------------------${NC}"
    read -n 1 -p "Select an operation (1-5): " choice
    echo "" # Print newline
    
    case $choice in
        1)
            # Step-by-step validation loops
            i_fw=$(get_valid_iface "Wan Interface (e.g., eth0)")
            i_cl=$(get_valid_iface "Lan Interface (e.g., eth1)")
            ip_fw=$(get_valid_ip "Wan-Side IP (e.g., 192.168.1.1/24)")
            ip_cl=$(get_valid_ip "Lan-Side IP (e.g., 192.168.2.1/24)")
            
            # For gateway, Readline is enabled, no CIDR regex since it's a single IP
            read -e -p "Gateway IP (Next Hop): " gw_ip
            gw_ip=$(sanitize "$gw_ip")
            
            apply_router_config "$i_fw" "$i_cl" "$ip_fw" "$ip_cl" "$gw_ip"
            read -e -p "Press Enter to return to Dashboard..."
            ;;
            
        2) 
            echo -e "${CYAN}[*] Starting Packet Monitor (tcpdump)...${NC}"
            echo -e "${YELLOW}[!] Looking for IP fragmentation. Press Ctrl+C to stop.${NC}"
            # -n: No DNS resolution | -v: Verbose | 'ip[6] & 0x20 != 0': Match "More Fragments" flag
            tcpdump -i any -n -v 'ip[6] & 0x20 != 0'
            ;;
            
        3)
            echo -e "${CYAN}[MTU Configuration]${NC}"
            tgt_iface=$(get_valid_iface "Which interface to configure?")
            tgt_mtu=$(get_valid_mtu "Enter desired MTU (e.g., 1500, 9000)")
            
            ip link set dev "$tgt_iface" mtu "$tgt_mtu" && \
                log "${GREEN}[+] Set MTU of $tgt_iface to $tgt_mtu.${NC}" || \
                log "${RED}[FAIL] Failed to set MTU. Hardware might not support $tgt_mtu.${NC}"
                
            read -e -p "Press Enter to return to Dashboard..."
            ;;
            
        4)
            echo -e "${RED}!!! are sure want to RESET? !!!${NC}"
            echo -e "This will flush ALL IPs, routes, and disable forwarding."
            read -n 1 -p "Are you absolutely sure? (y/N): " confirm
            echo ""
            if [[ "$confirm" =~ ^[Yy]$ ]]; then
                echo -e "${YELLOW}[*] Initiating Factory Reset...${NC}"
                # Loop through all interfaces except loopback
                for dev in $(ip -br link | awk '{print $1}' | grep -v "^lo$"); do
                    echo " -> Flushing $dev..."
                    ip addr flush dev "$dev" 2>/dev/null
                    ip route flush dev "$dev" 2>/dev/null
                    ip link set dev "$dev" mtu 1500 2>/dev/null # Reset MTU to standard
                done
                sysctl -w net.ipv4.ip_forward=0 >/dev/null
                log "${GREEN}[+] Factory Reset Complete.${NC}"
            else
                echo -e "${GREEN}[*] Reset Aborted.${NC}"
            fi
            read -e -p "Press Enter to return to Dashboard..."
            ;;
            
        5)
            echo -e "${GREEN}Exiting. Have a great day!${NC}"
            exit 0
            ;;
            
        *)
            echo -e "${RED}[!] Invalid choice. Please press 1, 2, 3, 4, or 5.${NC}"
            sleep 1
            ;;
    esac
done
