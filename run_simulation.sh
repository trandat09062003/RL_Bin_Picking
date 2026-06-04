#!/bin/bash
# ==============================================================================
# Premium Automation Script: UR10 Reinforcement Learning Simulation & Livestream
# Developed for Antigravity AI Pair Programming Session
# ==============================================================================

set -e

# Color variables for stunning terminal UI
GREEN="\033[1;32m"
BLUE="\033[1;34m"
YELLOW="\033[1;33m"
CYAN="\033[1;36m"
RED="\033[1;31m"
BOLD="\033[1m"
RESET="\033[0m"

clear || true
echo -e "${BLUE}======================================================================${RESET}"
echo -e "${BOLD}${CYAN}          🤖 UR10 ROBOTIC GRASPING SIMULATION MANAGER 🤖${RESET}"
echo -e "${BLUE}======================================================================${RESET}"
echo -e "${YELLOW}Hardware Config:${RESET} NVIDIA GeForce GTX 1080 Ti (RTX-bypassed Compatibility Mode)"
echo -e "${YELLOW}Container Name:${RESET}  isaac-sim (nvcr.io/nvidia/isaac-sim:2022.1.1)"
echo -e "${BLUE}----------------------------------------------------------------------${RESET}"

# 1. Choose Livestream mode
CHOICE=$1
if [ -z "$CHOICE" ]; then
    echo -e "${BOLD}Select your preferred visualization method:${RESET}"
    echo -e "  [1] ${GREEN}WebSocket${RESET} (Alternative browser-based streaming)"
    echo -e "  [2] ${GREEN}Native Client${RESET} (Connects to Omniverse Streaming Client on Host)"
    echo -e "  [3] ${GREEN}WebRTC${RESET} (Zero-install! View directly inside any web browser - Recommended)"
    echo -e "  [4] ${GREEN}Headless${RESET} (No simulation visualization, console logs only)"
    echo -ne "\nEnter choice [1-4] (Default is 3): "
    read -r CHOICE
fi

STREAM_TYPE="webrtc"
case $CHOICE in
    1|websocket|WebSocket) STREAM_TYPE="websocket" ;;
    2|native|Native) STREAM_TYPE="native" ;;
    3|webrtc|WebRTC) STREAM_TYPE="webrtc" ;;
    4|headless|Headless) STREAM_TYPE="headless" ;;
    *) STREAM_TYPE="webrtc" ;;
esac

echo -e "\n${YELLOW}[+] Selected Stream Mode:${RESET} ${BOLD}${STREAM_TYPE}${RESET}"

# 2. Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo -e "${RED}[!] Docker is not running or current user does not have permission.${RESET}"
    echo -e "Attempting to run using 'sg docker' wrapper..."
    DOCKER_CMD="sg docker -c"
else
    DOCKER_CMD="eval"
fi

# Ensure persistent mount directories exist on host
mkdir -p /home/aics/docker/isaac-sim/cache/ov
mkdir -p /home/aics/docker/isaac-sim/cache/pip
mkdir -p /home/aics/docker/isaac-sim/cache/glcache
mkdir -p /home/aics/docker/isaac-sim/cache/computecache
mkdir -p /home/aics/docker/isaac-sim/logs
mkdir -p /home/aics/docker/isaac-sim/config
mkdir -p /home/aics/docker/isaac-sim/data
mkdir -p /home/aics/docker/isaac-sim/documents
mkdir -p /home/aics/isaac_sim_miniconda3

# 3. Check if Container exists
CONTAINER_EXISTS=$($DOCKER_CMD "docker ps -a --format '{{.Names}}'" | grep -w "isaac-sim" || true)

if [ -z "$CONTAINER_EXISTS" ]; then
    echo -e "${YELLOW}[+] Creating new 'isaac-sim' container with persistent mounts...${RESET}"
    $DOCKER_CMD "docker run --name isaac-sim -d --entrypoint bash -t --gpus all -e \"ACCEPT_EULA=Y\" --network=host \
    -v /home/aics/docker/isaac-sim/cache/ov:/root/.cache/ov:rw \
    -v /home/aics/docker/isaac-sim/cache/pip:/root/.cache/pip:rw \
    -v /home/aics/docker/isaac-sim/cache/glcache:/root/.cache/nvidia/GLCache:rw \
    -v /home/aics/docker/isaac-sim/cache/computecache:/root/.nv/ComputeCache:rw \
    -v /home/aics/docker/isaac-sim/logs:/root/.nvidia-omniverse/logs:rw \
    -v /home/aics/docker/isaac-sim/config:/root/.nvidia-omniverse/config:rw \
    -v /home/aics/docker/isaac-sim/data:/root/.local/share/ov/data:rw \
    -v /home/aics/docker/isaac-sim/documents:/root/Documents:rw \
    -v /home/aics/isaac_sim_miniconda3:/root/miniconda3:rw \
    -v /home/aics/OmniIsaacGymEnvs-UR10Reacher:/root/OmniIsaacGymEnvs-UR10Reacher:rw \
    nvcr.io/nvidia/isaac-sim:2022.1.1 -c \"tail -f /dev/null\""
else
    # Start container if it is stopped
    CONTAINER_RUNNING=$($DOCKER_CMD "docker ps --format '{{.Names}}'" | grep -w "isaac-sim" || true)
    if [ -z "$CONTAINER_RUNNING" ]; then
        echo -e "${YELLOW}[+] Starting existing stopped container 'isaac-sim'...${RESET}"
        $DOCKER_CMD "docker start isaac-sim"
    else
        echo -e "${GREEN}[+] Container 'isaac-sim' is already running in background.${RESET}"
    fi
fi

# 4. Check if Conda environment is configured inside container
echo -e "${YELLOW}[+] Verifying environment inside container...${RESET}"
CONDA_CONFIGURED=$($DOCKER_CMD "docker exec isaac-sim [ -f /root/miniconda3/envs/isaac-sim/bin/python ] && echo 'yes' || echo 'no'")

if [ "$CONDA_CONFIGURED" = "no" ]; then
    echo -e "${YELLOW}[!] Conda environment not found. Setting up persistent environment...${RESET}"
    echo -e "${BLUE}[1/5] Updating packages inside container...${RESET}"
    $DOCKER_CMD "docker exec isaac-sim apt-get update"
    $DOCKER_CMD "docker exec isaac-sim apt-get install -y git wget vim psmisc"

    # Check if miniconda base is already present
    MINICONDA_BASE_EXISTS=$($DOCKER_CMD "docker exec isaac-sim [ -f /root/miniconda3/bin/conda ] && echo 'yes' || echo 'no'")
    if [ "$MINICONDA_BASE_EXISTS" = "no" ]; then
        echo -e "${BLUE}[2/5] Installing Miniconda to persistent host directory...${RESET}"
        $DOCKER_CMD "docker exec isaac-sim wget https://repo.anaconda.com/miniconda/Miniconda3-py39_4.12.0-Linux-x86_64.sh -O /root/miniconda.sh"
        $DOCKER_CMD "docker exec isaac-sim bash /root/miniconda.sh -b -u -p /root/miniconda3"
        $DOCKER_CMD "docker exec isaac-sim rm /root/miniconda.sh"
    else
        echo -e "${GREEN}[+] Miniconda base is already installed. Skipping base installation...${RESET}"
    fi

    echo -e "${BLUE}[3/5] Applying legacy hardware patch for setup_python_env.sh...${RESET}"
    $DOCKER_CMD "docker exec isaac-sim cp /isaac-sim/setup_python_env.sh /isaac-sim/setup_python_env.sh.bak"
    $DOCKER_CMD "docker exec isaac-sim cp /root/OmniIsaacGymEnvs-UR10Reacher/isaac_sim-2022.1.1-patch/linux/setup_python_env.sh /isaac-sim/setup_python_env.sh"

    echo -e "${BLUE}[4/5] Creating conda environment 'isaac-sim' (this can take a few minutes)...${RESET}"
    $DOCKER_CMD "docker exec isaac-sim /root/miniconda3/bin/conda env create -f /isaac-sim/environment.yml"

    echo -e "${BLUE}[5/5] Installing OmniIsaacGymEnvs-UR10Reacher package in editable mode...${RESET}"
    $DOCKER_CMD "docker exec isaac-sim /root/miniconda3/envs/isaac-sim/bin/pip install -e /root/OmniIsaacGymEnvs-UR10Reacher"
    
    echo -e "${GREEN}[+] Persistent environment configured successfully! Next startup will be instant!${RESET}"
else
    echo -e "${GREEN}[+] Persistent environment is fully configured. Launching immediately...${RESET}"
fi

# Ensure runs directory has proper permissions
$DOCKER_CMD "docker exec isaac-sim chmod -R 777 /root/OmniIsaacGymEnvs-UR10Reacher/runs || true"

# 5. Launch Simulation
echo -e "${BLUE}======================================================================${RESET}"
echo -e "${BOLD}${GREEN}🚀 LAUNCHING UR10 SIMULATION IN EVALUATION MODE 🚀${RESET}"
echo -e "${BLUE}======================================================================${RESET}"

if [ "$STREAM_TYPE" = "websocket" ]; then
    echo -e "${CYAN}Web browser view active! Please navigate to:${RESET}"
    echo -e "${BOLD}➡️  http://localhost:8000/   -or-   http://localhost:8011/${RESET}"
elif [ "$STREAM_TYPE" = "native" ]; then
    echo -e "${CYAN}Omniverse Streaming Client active!${RESET}"
    echo -e "Please open the Streaming Client application on your host Ubuntu and connect to:"
    echo -e "${BOLD}➡️  127.0.0.1${RESET}"
elif [ "$STREAM_TYPE" = "webrtc" ]; then
    echo -e "${CYAN}WebRTC view active! Please navigate to:${RESET}"
    echo -e "${BOLD}➡️  http://localhost:8211/streaming/webrtc-demo/?server=127.0.0.1${RESET}"
fi
echo -e "${YELLOW}Press Ctrl+C inside this terminal to stop the simulation.${RESET}"
echo -e "${BLUE}----------------------------------------------------------------------${RESET}"

# Execute standalone python script in evaluation mode
$DOCKER_CMD "docker exec -w /root/OmniIsaacGymEnvs-UR10Reacher -e ENABLE_LIVESTREAM=$STREAM_TYPE isaac-sim bash -c '
source /root/miniconda3/etc/profile.d/conda.sh && \
conda activate isaac-sim && \
source /isaac-sim/setup_conda_env.sh && \
python omniisaacgymenvs/scripts/rlgames_train.py \
    task=UR10Reacher \
    test=True \
    checkpoint=runs/UR10Reacher/nn/UR10Reacher.pth \
    num_envs=1 \
    headless=True \
    sim_device=cpu \
    pipeline=cpu' || true"

echo -e "\n${YELLOW}[+] Simulation stopped.${RESET}"
echo -e "Container 'isaac-sim' remains active in background. Run 'docker stop isaac-sim' if you wish to release resources."
