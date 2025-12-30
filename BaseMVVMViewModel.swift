import Foundation
import RxSwift
import RxRelay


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
protocol BaseMVVMViewModel: AnyObject {
    
    associatedtype State
    associatedtype Action
    associatedtype Mutation
    
    var state    : BehaviorRelay<State>   { get }
    var action   : PublishRelay<Action>   { get }
    var mutation : PublishRelay<Mutation> { get }
    
    func mutate(action: Action, with state: State)
    
    /// This is a pure function, reduce to new State.
    /// DON'T MAKE SIDE EFFECT HERE
    func reduce(previousState: State, mutation: Mutation) -> State?
}


public
extension BaseMVVMViewModel {
    /// Hàm dựng luồng dữ liệu MVVM giữa các biến `state`, `action`, `mutation`
    func setupFlow(disposeBag: DisposeBag) {
        action
            .withLatestFrom(state, resultSelector: { (action, state) -> (Action, State) in
                return (action, state)
            })
            .subscribe(onNext: { [weak self] (action, state) in
                self?.mutate(action: action, with: state)
            })
            .disposed(by: disposeBag)
        
        mutation
            .withLatestFrom(state, resultSelector: { (mutation, state) -> (Mutation, State) in
                return (mutation, state)
            })
            .compactMap { [weak self] (mutation, state) in
                self?.reduce(previousState: state, mutation: mutation)
            }
            .bind(to: state)
            .disposed(by: disposeBag)
    }
}
