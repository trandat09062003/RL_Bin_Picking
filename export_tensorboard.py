import os
import glob
import pandas as pd
from tensorboard.backend.event_processing import event_accumulator

def export_latest_run():
    log_dir = "runs/UR10Reacher/summaries"
    event_files = sorted(glob.glob(os.path.join(log_dir, "events.out.tfevents.*")))
    
    if not event_files:
        print("❌ Không tìm thấy file sự kiện TensorBoard nào!")
        return

    latest_file = event_files[-1]
    print(f"📊 Đang đọc file logs mới nhất: {latest_file}")

    # Load event accumulator
    ea = event_accumulator.EventAccumulator(latest_file)
    ea.Reload()

    # Get available tags
    tags = ea.Tags()
    print("Tags tìm thấy:", list(tags.keys()))

    # Extract rewards or losses if present
    data = {}
    
    # We look for common scalar tags in RL-games/IsaacGym like reward, total_loss, etc.
    scalar_tags = ea.scalars.Keys()
    
    for tag in scalar_tags:
        events = ea.scalars.Items(tag)
        steps = [e.step for e in events]
        values = [e.value for e in events]
        times = [e.wall_time for e in events]
        
        df = pd.DataFrame({
            "Step": steps,
            tag: values
        })
        
        # Clean tag name for filename/columns
        clean_tag = tag.replace("/", "_")
        csv_name = f"runs/UR10Reacher/{clean_tag}.csv"
        df.to_csv(csv_name, index=False)
        print(f"✅ Đã xuất dữ liệu tag '{tag}' ra file: {csv_name}")
        
        data[tag] = df

    # Print a summary of the reward tag if it exists
    reward_tag = None
    for tag in scalar_tags:
        if "reward" in tag.lower():
            reward_tag = tag
            break
            
    if reward_tag and reward_tag in data:
        df = data[reward_tag]
        print("\n📋 TÓM TẮT TIẾN TRÌNH PHẦN THƯỞNG (REWARDS) ĐÃ HUẤN LUYỆN:")
        print("="*60)
        print(df.tail(15).to_string(index=False))
        print("="*60)
    else:
        print("\n⚠️ Chưa có đủ số lượng epochs lớn để ghi nhận tag reward chi tiết, hãy chạy huấn luyện lâu hơn một chút nhé!")

if __name__ == "__main__":
    export_latest_run()
