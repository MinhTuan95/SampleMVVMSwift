# BaseCombineMVVMViewModel

## Giới thiệu

`BaseCombineMVVMViewModel` là protocol nền tảng để xây dựng ViewModel
theo mô hình **MVVM + Combine**, được thiết kế dựa trên ý tưởng của
**ReactorKit** nhưng đã được đơn giản hóa và tùy biến cho phù hợp với
kiến trúc dự án.

Mục tiêu chính: - Luồng dữ liệu một chiều, rõ ràng - Dễ đọc, dễ debug -
Tách biệt rõ Action -- Mutation -- State - Phù hợp cho cả UIKit và
SwiftUI

------------------------------------------------------------------------

## Kiến trúc tổng thể

View -\> Action -\> mutate(action:with:) -\> Mutation -\>
reduce(previousState:mutation:) -\> State -\> View

------------------------------------------------------------------------

## Các thành phần chính

### State

-   Đại diện cho toàn bộ trạng thái UI
-   Thường là struct
-   Bất biến

### Action

-   Đại diện cho hành động từ View
-   Không chứa logic xử lý

### Mutation

-   Đại diện cho thay đổi nhỏ của State
-   Được tạo ra từ mutate

------------------------------------------------------------------------

## setupFlow()

Bind: - action -\> mutate - mutation -\> reduce -\> state

⚠️ Bắt buộc gọi trong init của ViewModel.

------------------------------------------------------------------------

## Best Practices

NÊN: - Giữ State nhỏ, dễ đọc - Mỗi Mutation chỉ thay đổi một phần state

KHÔNG NÊN: - Thay đổi state trực tiếp trong mutate - Gọi API trong
reduce

------------------------------------------------------------------------

Maintainer: iOS Team
