//
//  BaseCombineMVVMViewModel.swift
//  GComponents
//
//  Created by Lương Minh Tuấn on 26/11/24.
//

import Combine


/// Protocol cơ bản cho ViewModel theo mô hình MVVM kết hợp với Combine.
/// Dựa theo ReactorKit (https://github.com/ReactorKit/ReactorKit) nhưng giảm lược + bổ sung
/// cho phù hợp với dự án
///
/// Sử dụng: conform VM theo protocol này và gọi `.setupFlow(disposeBag:)` ở hàm `init`.
///
/// Các thành phần chính:
///  - `state`: State hiện tại của View (dùng để hiển thị UI)
///  - `action`: Các hành động thực hiện của view được trigger qua biến này (vd: click, pull to refresh, drag, ...)
///  - `mutation`: Các Mutation (biến đổi) của view (được lắng nghe trong hàm `func mutate(action: Action, with state: State)`
///
/// Luồng dữ liệu MVVM
///  1. View -> ViewModel -> Model
///     - `action`-> bind/subscribe -> `mutate(action: Action, with state: State)` -> `mutation`
///
///  2. Model -> ViewModel -> View
///     - `mutation` -> accept -> `reduce(previousState: State, mutation: Mutation) -> State?` -> `state`
///
///  3. View Controller sẽ lắng nghe state thông qua hàm subscribe để thay đổi UI
///
///  4. Nếu có `navigation` mà không biển đổi dữ liệu, `navigation` sẽ được thay đổi ngay trong hàm `mutate(action: Action, with state: State)` mà không trigger `mutation`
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
