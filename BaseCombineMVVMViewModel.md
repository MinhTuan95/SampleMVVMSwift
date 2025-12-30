BaseCombineMVVMViewModel

Giới thiệu

BaseCombineMVVMViewModel là protocol nền tảng để xây dựng ViewModel theo mô hình MVVM + Combine, được thiết kế dựa trên ý tưởng của ReactorKit nhưng đã được đơn giản hóa và tùy biến cho phù hợp với kiến trúc dự án.

Mục tiêu chính:
	•	Luồng dữ liệu một chiều, rõ ràng
	•	Dễ đọc, dễ debug
	•	Tách biệt rõ Action – Mutation – State
	•	Phù hợp cho cả UIKit và SwiftUI

⸻

Kiến trúc tổng thể

View
  │
  ▼
Action  ──►  mutate(action:with:)  ──►  Mutation
                                              │
                                              ▼
                                      reduce(previousState:mutation:)
                                              │
                                              ▼
                                            State
                                              │
                                              ▼
                                            View

Nguyên tắc
	•	View chỉ gửi Action
	•	ViewModel xử lý logic trong mutate
	•	State chỉ được thay đổi thông qua reduce
	•	Không mutate trực tiếp state trong View

⸻

Các thành phần chính

1. State
	•	Đại diện cho toàn bộ trạng thái UI
	•	Thường là struct
	•	Bất biến (immutable)

struct State {
    var isLoading: Bool
    var items: [Item]
}


⸻

2. Action
	•	Đại diện cho hành động từ View
	•	Không chứa logic xử lý

enum Action {
    case onAppear
    case refresh
    case didSelectItem(Int)
}


⸻

3. Mutation
	•	Đại diện cho thay đổi nhỏ của State
	•	Được tạo ra từ mutate

enum Mutation {
    case setLoading(Bool)
    case setItems([Item])
}


⸻

Luồng xử lý chi tiết

1. View → Action

viewModel.action.send(.onAppear)


⸻

2. Action → mutate

func mutate(action: Action, with state: State) {
    switch action {
    case .onAppear:
        mutation.send(.setLoading(true))
        loadData()
    }
}

⚠️ Lưu ý:
	•	mutate là nơi xử lý side-effect (API, navigation, analytics…)
	•	Có thể trigger navigation trực tiếp tại đây nếu không làm thay đổi State

⸻

3. Mutation → reduce

func reduce(previousState: State, mutation: Mutation) -> State? {
    var newState = previousState
    
    switch mutation {
    case .setLoading(let isLoading):
        newState.isLoading = isLoading
        return newState

    case .setItems(let items):
        newState.items = items
        newState.isLoading = false
        return newState
    }
}

	•	reduce không làm side-effect
	•	Chỉ chuyển đổi State cũ → State mới
	•	Trả về nil nếu không cần update UI

⸻

setupFlow()

func setupFlow()

Chức năng
	•	Bind action → mutate
	•	Bind mutation → reduce → state
	•	Quản lý vòng đời bằng cancellables

Cách dùng

⚠️ BẮT BUỘC gọi trong init của ViewModel

init() {
    setupFlow()
}


⸻

Ví dụ hoàn chỉnh

final class SampleViewModel: BaseCombineMVVMViewModel {

    struct State {
        var count: Int = 0
    }

    enum Action {
        case increase
        case decrease
    }

    enum Mutation {
        case setCount(Int)
    }

    @Published var state: State = .init()
    let action = PassthroughSubject<Action, Never>()
    let mutation = PassthroughSubject<Mutation, Never>()
    var cancellables = Set<AnyCancellable>()

    init() {
        setupFlow()
    }

    func mutate(action: Action, with state: State) {
        switch action {
        case .increase:
            mutation.send(.setCount(state.count + 1))
        case .decrease:
            mutation.send(.setCount(state.count - 1))
        }
    }

    func reduce(previousState: State, mutation: Mutation) -> State? {
        var newState = previousState
        switch mutation {
        case .setCount(let value):
            newState.count = value
            return newState
        }
    }
}


⸻

Best Practices

✅ NÊN
	•	Giữ State nhỏ, dễ đọc
	•	Mỗi Mutation chỉ thay đổi 1 phần state
	•	Logic phức tạp nên tách ra service / usecase

❌ KHÔNG NÊN
	•	Thay đổi state trực tiếp trong mutate
	•	Gọi API trong reduce
	•	Đặt logic UI trong ViewModel

⸻

So sánh nhanh với ReactorKit

ReactorKit	BaseCombineMVVMViewModel
RxSwift	Combine
Action → Mutation → State	Action → Mutation → State
Reactor	ViewModel
mutate trả Observable	mutate xử lý trực tiếp


⸻

Khi nào nên dùng?
	•	App dùng Combine
	•	Muốn luồng dữ liệu rõ ràng
	•	Tránh state bị thay đổi ngầm
	•	Dễ debug & maintain lâu dài

⸻

Ghi chú
	•	Có thể mở rộng thêm Effect, Navigation, ErrorState nếu cần
	•	Phù hợp cho kiến trúc MVVM thuần, không phụ thuộc framework ngoài

⸻

