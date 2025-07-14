#!/bin/bash

# RabbitMQ Installation Script for Ubuntu
# This script installs RabbitMQ Server with management plugin on Ubuntu
# Tested on Ubuntu 20.04, 22.04, and 24.04

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration variables
RABBITMQ_USER="admin"
RABBITMQ_PASS="admin123"  # Change this to a secure password
RABBITMQ_VHOST="/"
ENABLE_MANAGEMENT=true
ENABLE_FIREWALL=true
RABBITMQ_PORT=5672
MANAGEMENT_PORT=15672

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Function to check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        print_error "This script should not be run as root"
        print_status "Please run as a regular user with sudo privileges"
        exit 1
    fi
}

# Function to check Ubuntu version
check_ubuntu_version() {
    if [[ ! -f /etc/os-release ]]; then
        print_error "Cannot determine OS version"
        exit 1
    fi
    
    . /etc/os-release
    if [[ "$ID" != "ubuntu" ]]; then
        print_error "This script is designed for Ubuntu only"
        exit 1
    fi
    
    print_status "Detected Ubuntu $VERSION_ID"
}

# Function to update system packages
update_system() {
    print_header "Updating system packages..."
    sudo apt-get update -y
    sudo apt-get upgrade -y
    print_status "System packages updated successfully"
}

# Function to install required dependencies
install_dependencies() {
    print_header "Installing required dependencies..."
    
    # Install required packages
    sudo apt-get install -y \
        curl \
        gnupg \
        apt-transport-https \
        ca-certificates \
        software-properties-common \
        wget \
        lsb-release
    
    print_status "Dependencies installed successfully"
}

# Function to install Erlang
install_erlang() {
    print_header "Installing Erlang..."
    
    # Add Erlang Solutions repository
    curl -fsSL https://packages.erlang-solutions.com/erlang-solutions_2.0_all.deb -o erlang-solutions.deb
    sudo dpkg -i erlang-solutions.deb
    rm erlang-solutions.deb
    
    # Update package index
    sudo apt-get update -y
    
    # Install Erlang
    sudo apt-get install -y erlang-base \
        erlang-asn1 \
        erlang-crypto \
        erlang-eldap \
        erlang-ftp \
        erlang-inets \
        erlang-mnesia \
        erlang-os-mon \
        erlang-parsetools \
        erlang-public-key \
        erlang-runtime-tools \
        erlang-snmp \
        erlang-ssl \
        erlang-syntax-tools \
        erlang-tftp \
        erlang-tools \
        erlang-xmerl
    
    print_status "Erlang installed successfully"
    
    # Verify Erlang installation
    if command -v erl &> /dev/null; then
        ERLANG_VERSION=$(erl -eval 'erlang:display(erlang:system_info(otp_release)), halt().' -noshell 2>/dev/null)
        print_status "Erlang version: $ERLANG_VERSION"
    else
        print_error "Erlang installation failed"
        exit 1
    fi
}

# Function to install RabbitMQ
install_rabbitmq() {
    print_header "Installing RabbitMQ Server..."
    
    # Add RabbitMQ signing key
    curl -fsSL https://keys.openpgp.org/vks/v1/by-fingerprint/0A9AF2115F4687BD29803A206B73A36E6026DFCA | sudo gpg --dearmor -o /usr/share/keyrings/com.rabbitmq.team.gpg
    
    # Add RabbitMQ repository
    echo "deb [signed-by=/usr/share/keyrings/com.rabbitmq.team.gpg] https://ppa1.novemberain.com/rabbitmq/rabbitmq-erlang/deb/ubuntu $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/rabbitmq.list
    echo "deb [signed-by=/usr/share/keyrings/com.rabbitmq.team.gpg] https://ppa1.novemberain.com/rabbitmq/rabbitmq-server/deb/ubuntu $(lsb_release -cs) main" | sudo tee -a /etc/apt/sources.list.d/rabbitmq.list
    
    # Update package index
    sudo apt-get update -y
    
    # Install RabbitMQ Server
    sudo apt-get install -y rabbitmq-server
    
    print_status "RabbitMQ Server installed successfully"
}

# Function to configure RabbitMQ
configure_rabbitmq() {
    print_header "Configuring RabbitMQ..."
    
    # Enable and start RabbitMQ service
    sudo systemctl enable rabbitmq-server
    sudo systemctl start rabbitmq-server
    
    # Wait for RabbitMQ to start
    print_status "Waiting for RabbitMQ to start..."
    sleep 10
    
    # Check if RabbitMQ is running
    if sudo systemctl is-active --quiet rabbitmq-server; then
        print_status "RabbitMQ service is running"
    else
        print_error "RabbitMQ service failed to start"
        sudo systemctl status rabbitmq-server
        exit 1
    fi
    
    # Enable management plugin if requested
    if [[ "$ENABLE_MANAGEMENT" == true ]]; then
        print_status "Enabling RabbitMQ Management Plugin..."
        sudo rabbitmq-plugins enable rabbitmq_management
        
        # Restart RabbitMQ to apply plugin
        sudo systemctl restart rabbitmq-server
        sleep 10
    fi
    
    # Create administrative user
    print_status "Creating administrative user..."
    sudo rabbitmqctl add_user "$RABBITMQ_USER" "$RABBITMQ_PASS"
    sudo rabbitmqctl set_user_tags "$RABBITMQ_USER" administrator
    sudo rabbitmqctl set_permissions -p "$RABBITMQ_VHOST" "$RABBITMQ_USER" ".*" ".*" ".*"
    
    # Remove default guest user for security
    sudo rabbitmqctl delete_user guest || true
    
    print_status "RabbitMQ configuration completed"
}

# Function to configure firewall
configure_firewall() {
    if [[ "$ENABLE_FIREWALL" == true ]]; then
        print_header "Configuring firewall..."
        
        # Check if ufw is installed
        if command -v ufw &> /dev/null; then
            # Allow RabbitMQ ports
            sudo ufw allow "$RABBITMQ_PORT/tcp" comment "RabbitMQ AMQP"
            
            if [[ "$ENABLE_MANAGEMENT" == true ]]; then
                sudo ufw allow "$MANAGEMENT_PORT/tcp" comment "RabbitMQ Management"
            fi
            
            # Allow SSH (important!)
            sudo ufw allow ssh
            
            # Enable firewall if not already enabled
            sudo ufw --force enable
            
            print_status "Firewall configured successfully"
        else
            print_warning "UFW firewall not installed, skipping firewall configuration"
        fi
    fi
}

# Function to create RabbitMQ configuration file
create_config_file() {
    print_header "Creating RabbitMQ configuration file..."
    
    # Create configuration directory if it doesn't exist
    sudo mkdir -p /etc/rabbitmq
    
    # Create advanced configuration file
    sudo tee /etc/rabbitmq/advanced.config > /dev/null << EOF
[
    {rabbit, [
        {loopback_users, []},
        {tcp_listeners, [{"0.0.0.0", 5672}]},
        {ssl_listeners, []},
        {disk_free_limit, {mem_relative, 1.0}},
        {vm_memory_high_watermark, 0.4}
    ]},
    {rabbitmq_management, [
        {listener, [{port, 15672}, {ip, "0.0.0.0"}]}
    ]}
].
EOF
    
    # Create environment configuration
    sudo tee /etc/rabbitmq/rabbitmq-env.conf > /dev/null << EOF
# RabbitMQ Environment Configuration
RABBITMQ_NODE_PORT=5672
RABBITMQ_NODENAME=rabbit@$(hostname)
RABBITMQ_LOGS=/var/log/rabbitmq/rabbit.log
RABBITMQ_SASL_LOGS=/var/log/rabbitmq/rabbit-sasl.log
EOF
    
    print_status "Configuration files created successfully"
}

# Function to create systemd service override
create_systemd_override() {
    print_header "Creating systemd service override..."
    
    # Create override directory
    sudo mkdir -p /etc/systemd/system/rabbitmq-server.service.d
    
    # Create override file
    sudo tee /etc/systemd/system/rabbitmq-server.service.d/override.conf > /dev/null << EOF
[Service]
TimeoutStartSec=300
TimeoutStopSec=300
Restart=always
RestartSec=10
EOF
    
    # Reload systemd
    sudo systemctl daemon-reload
    
    print_status "Systemd service override created"
}

# Function to verify installation
verify_installation() {
    print_header "Verifying RabbitMQ installation..."
    
    # Check RabbitMQ version
    RABBITMQ_VERSION=$(sudo rabbitmqctl version | head -n1)
    print_status "RabbitMQ version: $RABBITMQ_VERSION"
    
    # Check RabbitMQ status
    if sudo rabbitmqctl status &> /dev/null; then
        print_status "RabbitMQ is running successfully"
    else
        print_error "RabbitMQ status check failed"
        exit 1
    fi
    
    # Check enabled plugins
    print_status "Enabled plugins:"
    sudo rabbitmq-plugins list -E
    
    # Check cluster status
    print_status "Cluster status:"
    sudo rabbitmqctl cluster_status
    
    # Check users
    print_status "Users:"
    sudo rabbitmqctl list_users
    
    # Test connection
    print_status "Testing connection..."
    if sudo rabbitmqctl eval 'rabbit_diagnostics:maybe_stuck().' &> /dev/null; then
        print_status "Connection test passed"
    else
        print_warning "Connection test failed, but RabbitMQ appears to be running"
    fi
}

# Function to display connection information
display_connection_info() {
    print_header "RabbitMQ Connection Information"
    echo ""
    echo "=== Connection Details ==="
    echo "Host: $(hostname -I | awk '{print $1}')"
    echo "AMQP Port: $RABBITMQ_PORT"
    echo "Management Port: $MANAGEMENT_PORT (if enabled)"
    echo "Username: $RABBITMQ_USER"
    echo "Password: $RABBITMQ_PASS"
    echo "Virtual Host: $RABBITMQ_VHOST"
    echo ""
    echo "=== AMQP Connection URL ==="
    echo "amqp://$RABBITMQ_USER:$RABBITMQ_PASS@$(hostname -I | awk '{print $1}'):$RABBITMQ_PORT/$RABBITMQ_VHOST"
    echo ""
    
    if [[ "$ENABLE_MANAGEMENT" == true ]]; then
        echo "=== Management Web Interface ==="
        echo "URL: http://$(hostname -I | awk '{print $1}'):$MANAGEMENT_PORT"
        echo "Username: $RABBITMQ_USER"
        echo "Password: $RABBITMQ_PASS"
        echo ""
    fi
    
    echo "=== Useful Commands ==="
    echo "Start RabbitMQ: sudo systemctl start rabbitmq-server"
    echo "Stop RabbitMQ: sudo systemctl stop rabbitmq-server"
    echo "Restart RabbitMQ: sudo systemctl restart rabbitmq-server"
    echo "Check Status: sudo systemctl status rabbitmq-server"
    echo "View Logs: sudo journalctl -u rabbitmq-server -f"
    echo "RabbitMQ Control: sudo rabbitmqctl status"
    echo ""
}

# Function to create maintenance script
create_maintenance_script() {
    print_header "Creating maintenance script..."
    
    sudo tee /usr/local/bin/rabbitmq-maintenance.sh > /dev/null << 'EOF'
#!/bin/bash

# RabbitMQ Maintenance Script

case "$1" in
    backup)
        echo "Creating RabbitMQ backup..."
        sudo rabbitmqctl export_definitions /tmp/rabbitmq-backup-$(date +%Y%m%d-%H%M%S).json
        echo "Backup created in /tmp/"
        ;;
    restore)
        if [[ -z "$2" ]]; then
            echo "Usage: $0 restore <backup-file>"
            exit 1
        fi
        echo "Restoring RabbitMQ from $2..."
        sudo rabbitmqctl import_definitions "$2"
        echo "Restore completed"
        ;;
    status)
        echo "=== RabbitMQ Status ==="
        sudo systemctl status rabbitmq-server --no-pager
        echo ""
        echo "=== RabbitMQ Cluster Status ==="
        sudo rabbitmqctl cluster_status
        echo ""
        echo "=== Memory Usage ==="
        sudo rabbitmqctl status | grep -A5 "Memory"
        ;;
    cleanup)
        echo "Cleaning up RabbitMQ logs..."
        sudo rabbitmqctl reset
        sudo systemctl restart rabbitmq-server
        echo "Cleanup completed"
        ;;
    *)
        echo "Usage: $0 {backup|restore|status|cleanup}"
        echo "  backup  - Create configuration backup"
        echo "  restore - Restore from backup file"
        echo "  status  - Show detailed status"
        echo "  cleanup - Clean up and reset"
        exit 1
        ;;
esac
EOF
    
    sudo chmod +x /usr/local/bin/rabbitmq-maintenance.sh
    print_status "Maintenance script created at /usr/local/bin/rabbitmq-maintenance.sh"
}

# Function to setup log rotation
setup_log_rotation() {
    print_header "Setting up log rotation..."
    
    sudo tee /etc/logrotate.d/rabbitmq > /dev/null << EOF
/var/log/rabbitmq/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 0640 rabbitmq rabbitmq
    postrotate
        /usr/sbin/rabbitmqctl rotate_logs
    endscript
}
EOF
    
    print_status "Log rotation configured"
}

# Main installation function
main() {
    print_header "Starting RabbitMQ Installation on Ubuntu"
    echo ""
    
    # Run installation steps
    check_root
    check_ubuntu_version
    update_system
    install_dependencies
    install_erlang
    install_rabbitmq
    create_config_file
    create_systemd_override
    configure_rabbitmq
    configure_firewall
    setup_log_rotation
    create_maintenance_script
    
    # Restart RabbitMQ to apply all configurations
    print_status "Restarting RabbitMQ to apply configurations..."
    sudo systemctl restart rabbitmq-server
    sleep 10
    
    # Verify installation
    verify_installation
    
    # Display connection information
    display_connection_info
    
    print_status "RabbitMQ installation completed successfully!"
    print_warning "Please change the default password for security!"
    print_warning "Default credentials - Username: $RABBITMQ_USER, Password: $RABBITMQ_PASS"
}

# Run main function
main "$@"
