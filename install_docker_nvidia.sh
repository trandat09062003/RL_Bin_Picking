#!/bin/bash
set -e

echo "=== BẮT ĐẦU CÀI ĐẶT DOCKER TỰ ĐỘNG ==="

# 1. Cập nhật apt và cài đặt các gói cơ bản
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg

# 2. Thêm GPG key của Docker
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# 3. Thêm Docker Repository vào nguồn apt
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 4. Cài đặt Docker
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 5. Cấp quyền chạy Docker không cần sudo cho user hiện tại
sudo usermod -aG docker $USER

echo "=== ĐÃ CÀI ĐẶT DOCKER XONG. BẮT ĐẦU CÀI ĐẶT NVIDIA CONTAINER TOOLKIT ==="

# 6. Thêm repository của NVIDIA Container Toolkit
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor --yes -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

# 7. Cập nhật và cài đặt NVIDIA Container Toolkit
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit

# 8. Cấu hình Docker dùng NVIDIA runtime làm mặc định
sudo nvidia-ctk runtime configure --runtime=docker

# 9. Khởi động lại dịch vụ Docker
sudo systemctl restart docker

echo "=== CÀI ĐẶT HOÀN TẤT THÀNH CÔNG! ==="
echo "Hệ thống đang chuyển nhóm quyền sang 'docker'. Bạn có thể bắt đầu sử dụng lệnh docker ngay lập tức!"

# 10. Chuyển quyền nhóm
exec newgrp docker
