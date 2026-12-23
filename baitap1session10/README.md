# Bài 1 Session 10 – Quản lý topic dược phẩm

Kafka chạy ở chế độ KRaft trên một máy. Node 1 vừa là broker nhận dữ liệu tại `127.0.0.1:9092`, vừa là controller quản lý cụm tại `127.0.0.1:9093`. Mỗi partition có một bản sao vì bài thực hành chỉ dùng một broker.

| Topic | Partition | Mục đích |
| --- | ---: | --- |
| `medicine-stock-events` | 3 | Xử lý song song các sự kiện nhập và xuất kho. |
| `medicine-price-updates` | 1 | Giữ thứ tự các lần cập nhật giá trong cùng một partition. |
| `pharmacy-notifications` | 2 | Chia tải khi xử lý thông báo. |

## Chạy trên Windows

Mở PowerShell tại thư mục `baitap1session10` với JDK 21. Chạy lần lượt hai lệnh sau.

```powershell
.\start-kafka.ps1
.\topics.ps1
```

Lần đầu, script tải Apache Kafka 4.4.0, kiểm tra SHA-512 và khởi tạo KRaft theo [hướng dẫn Kafka](https://kafka.apache.org/quickstart/). Thư viện, log và dữ liệu nằm trong `%LOCALAPPDATA%\MicroservicesExercises\session10-kafka`. Lần sau chạy lại vẫn dùng các topic cũ.

## Kiểm tra bằng CLI

```powershell
.\topics.ps1 -CheckOnly
```

Lệnh này dùng Kafka CLI với `--list` để liệt kê topic và `--describe` để xem từng partition. Đối chiếu `PartitionCount` với bảng trên. Trong [kết quả đã chạy](ket-qua-cli.txt), cả 6 partition đều có `Leader` và `Isr` bằng 1.

Khi cần dừng broker của bài tập, chạy `.\start-kafka.ps1 -Stop`.
