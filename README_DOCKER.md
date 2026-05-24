# 🐳 HƯỚNG DẪN CHẠY HUẤN LUYỆN UR10 REACHER VỚI DOCKER

Tài liệu này hướng dẫn chi tiết cách quản lý môi trường Docker, chạy huấn luyện Reinforcement Learning cho UR10 Reacher, kiểm tra kết quả và theo dõi tiến trình trực quan.

---

## 📌 1. Quản lý Vòng đời Docker Container

Container của bạn có tên là `isaac-sim`. Hãy sử dụng các lệnh dưới đây trên máy host để kiểm tra và quản lý trạng thái của container:

* **Kiểm tra xem container có đang chạy không:**
  ```bash
  sg docker -c "docker ps -a"
  ```
* **Khởi động container (nếu trạng thái là `Exited`):**
  ```bash
  sg docker -c "docker start isaac-sim"
  ```
* **Dừng container (nếu muốn giải phóng GPU/RAM):**
  ```bash
  sg docker -c "docker stop isaac-sim"
  ```

---

## 🚀 2. Các bước chạy Huấn luyện (Train)

### Bước 2.1: Truy cập vào Terminal của Docker
Từ máy host, mở Terminal mới và truy cập thẳng vào container bằng shell tương tác:
```bash
sg docker -c "docker exec -it isaac-sim bash"
```

### Bước 2.2: Kích hoạt môi trường Isaac Sim
Sau khi đã ở trong Docker (giao diện dòng lệnh đổi thành `/root#`), chạy các lệnh sau:
```bash
# 1. Kích hoạt Anaconda environment
source /root/miniconda3/etc/profile.d/conda.sh
conda activate isaac-sim

# 2. Thiết lập thư viện liên kết của Isaac Sim
source /isaac-sim/setup_conda_env.sh
```

### Bước 2.3: Di chuyển tới dự án & Chạy Train
```bash
# Di chuyển tới thư mục code dự án
cd /root/OmniIsaacGymEnvs-UR10Reacher

# Chạy huấn luyện (Sử dụng CPU Physics để đạt hiệu suất > 12,000 FPS và tránh lỗi phần cứng)
python omniisaacgymenvs/scripts/rlgames_train.py task=UR10Reacher headless=True num_envs=512 sim_device=cpu pipeline=cpu
```

---

## 📊 3. Theo dõi Tiến trình (TensorBoard)

Mỗi lần chạy huấn luyện, log sự kiện sẽ được xuất trực tiếp ra máy host của bạn tại thư mục `~/OmniIsaacGymEnvs-UR10Reacher/runs/`. 

Để xem biểu đồ huấn luyện sinh động:
1. Mở một **Terminal mới độc lập trên máy host** (không truy cập vào Docker).
2. Chạy lệnh:
   ```bash
   tensorboard --logdir=~/OmniIsaacGymEnvs-UR10Reacher/runs/UR10Reacher/summaries
   ```
3. Mở trình duyệt web của bạn và đi đến địa chỉ:
   ```
   http://localhost:6006
   ```

---

## 🎯 4. Chạy Kiểm tra Mô hình đã huấn luyện (Play/Evaluate)

Khi bạn muốn kiểm tra xem robot hoạt động thế nào sau khi huấn luyện xong (hoặc load checkpoint đã có), bạn có thể chạy chế độ Play bằng cách thêm tham số `checkpoint` và `test=True`:

```bash
# Truy cập vào Docker và chạy lệnh test (nhớ đổi đường dẫn checkpoint thành file .pth thực tế của bạn)
python omniisaacgymenvs/scripts/rlgames_train.py \
    task=UR10Reacher \
    headless=True \
    test=True \
    checkpoint=runs/UR10Reacher/nn/UR10Reacher.pth \
    num_envs=1 \
    sim_device=cpu \
    pipeline=cpu
```
