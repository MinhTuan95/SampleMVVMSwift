//
//  BaseCombineMVVMViewModel.swift
//  GComponents
//
//  Created by Lương Minh Tuấn on 26/11/24.
//

import Combine


/// Protocol cơ bản cho ViewModel theo mô hình **MVVM + Combine**
///
/// Ý tưởng được tham khảo từ ReactorKit (RxSwift) nhưng được **điều chỉnh lại cho Combine**:
/// - Sử dụng `PassthroughSubject` để phát `Action` và `Mutation`
/// - Sử dụng `sink` để subscribe
/// - Quản lý vòng đời bằng `Set<AnyCancellable>`
///
/// ## Cách sử dụng
/// - ViewModel conform protocol này
/// - Khởi tạo `state`, `action`, `mutation`
/// - Gọi `setupFlow()` trong `init`
///
/// ## Các thành phần chính
/// - `state`
///   Trạng thái hiện tại của View, dùng để render UI.
///   Thường là `struct` và được update **duy nhất** thông qua `reduce`.
///
/// - `action`
///   Các hành động từ View gửi lên ViewModel
///   (ví dụ: tap, pull-to-refresh, load more, onAppear…).
///
/// - `mutation`
///   Các thay đổi trung gian (state change intent),
///   được phát ra từ `mutate(action:with:)`.
///
/// ## Luồng dữ liệu (One-way data flow)
///
/// ### 1. View → ViewModel
/// ```
/// View
///   └─ action.send(Action)
///          ↓
///     mutate(action:with:)
///          ↓
///     mutation.send(Mutation)
/// ```
///
/// ### 2. ViewModel → View
/// ```
/// mutation
///   └─ sink
///        ↓
///     reduce(previousState:mutation:)
///        ↓
///     state (update)
///        ↓
///     View render UI
/// ```
///
/// ## Nguyên tắc
/// - `mutate`
///   - Xử lý logic nghiệp vụ, side-effects (API, navigation, analytics…)
///   - Không cập nhật trực tiếp `state`
///
/// - `reduce`
///   - Thuần (pure function)
///   - Không side-effect
///   - Chỉ chuyển `State cũ → State mới`
///
/// ## Navigation
/// - Nếu chỉ điều hướng mà **không làm thay đổi State**
///   → xử lý trực tiếp trong `mutate`
///   → **không cần phát `mutation`**
///
public
protocol BaseCombineMVVMViewModel: ObservableObject {
    associatedtype State
    associatedtype Action
    associatedtype Mutation
    
    var state        : State                               { get set }
    var action       : PassthroughSubject<Action, Never>   { get }
    var mutation     : PassthroughSubject<Mutation, Never> { get }
    var cancellables : Set<AnyCancellable>                 { get set }
    
    func mutate(action: Action, with state: State)
    func reduce(previousState: State, mutation: Mutation) -> State?
}

public extension BaseCombineMVVMViewModel {
    /// Hàm thiết lập luồng dữ liệu giữa `state`, `action`, và `mutation` .
    func setupFlow() {
        // Xử lý các action được gửi từ View
        action
            .sink { [weak self] action in
                guard let self = self else { return }
                self.mutate(action: action, with: self.state)
            }
            .store(in: &cancellables)
        
        mutation
            .compactMap { [weak self] mutation in
                guard let self = self else { return nil }
                return self.reduce(previousState: self.state, mutation: mutation)
            }
            .sink { [weak self] newState in
                self?.state = newState
            }
            .store(in: &cancellables)
    }
}
