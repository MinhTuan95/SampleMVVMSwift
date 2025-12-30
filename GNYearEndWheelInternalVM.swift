//
//  GNYearEndWheelInternalVM.swift
//  GNews
//
//  Created by Lương Minh Tuấn on 26/11/24.
//

import Foundation
import GComponents
import Then
import PromiseKit
import Combine
import SwiftUI


extension GNYearEndWheelInternalVM {
    struct Constant {
        /// Số phần trong vòng quay
        static let NUMBER_SECTIONS : Int    = 10
        /// Góc quay của 1 phần
        static let SECTION_ANGLE    : Double = {
            360 / Double(NUMBER_SECTIONS)
        }()
        static let ADDITIONAL_SPINS          = 360.0 * 10 // Thêm 10 vòng quay
    }
}

class GNYearEndWheelInternalVM: BaseCombineMVVMViewModel {
    // MARK: - Properties
    @Published var state: State = State()
    
    var action       = PassthroughSubject<Action, Never>()
    var mutation     = PassthroughSubject<Mutation, Never>()
    var cancellables = Set<AnyCancellable>()
    let navigation   = PassthroughSubject<Navigation, Never>()
    
    // MARK: - Initialization
    init() {
        setupFlow()
    }
    
    // MARK: - Mutation Handler
    func mutate(action: Action, with state: State) {
        switch action {
        case .getData:
            getListLuckyGift()
            getCountSpin()
            
        case .spinWheel:
            // Cần chặn để đảm bảo vòng quay được reset tránh spam
            guard !state.isSpinning,
                  state.wheelRotation == 0
            else { return }
            guard (state.countSpin ?? 0) > 0 else {
                navigation.send(.showError(error: GNActivitiesService.GNActivitiesError.emptyRotate))
                return
            }
            
            // Đánh dấu bắt đầu quay
            mutation.send(.startSpinning)
           
            // Bắt đầu quay vòng
            firstly {
                GNActivitiesService.pk_spinLuckyWheel()
            }
            .done { [weak self] datas in
                guard let self = self,
                      let gift = datas.first
                else { return }
                
                // Giảm số lượt quay, nếu quay vào ô thêm lượt thì giữ nguyên, Update thêm quà nếu quay được
                switch gift.type {
                case .LUCKY_GIFT_CODE_2024:
                    // Delay hiển thị nút quà của bạn
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                        guard let self = self else { return }
                        self.mutation.send(.updateListGiftAndCountSpint(
                            listGift : datas,
                            count    : (state.countSpin ?? 0) - 1
                        ))
                    }
                case .LUCKY_WISH_CODE_2024:
                    self.mutation.send(.updateCountSpin(count: (state.countSpin ?? 0) - 1))
                    
                case .ADD_SPIN_CODE_2024:
                    break
                }
                
                let resultIndex = gift.type.index
                
                // Tính toán góc đích
                let targetAngle = self.calculateTargetAngle(for: resultIndex)
                
                // Bắt đầu xoay
                self.startSpinAnimation(to: targetAngle) { [weak self] in
                    guard let self = self else { return }
                    
                    // Kết thúc quay, cập nhật trạng thái
                    self.mutation.send(.stopSpinning(resultIndex: resultIndex))
                    self.navigation.send(.showDetailLuckyGift(gift: gift))
                }
            }
            .catch { [weak self] error in
                guard let self = self else { return }
                self.mutation.send(.updateDataError)
                self.navigation.send(.showError(error: error))
            }
            
        case .resetWheelRotation:
            mutation.send(.updateWheelRotation(
                rotation    : 0,
                isAnimating : false
            ))
        }
    }
    
    // MARK: - Reducer
    func reduce(previousState: State, mutation: Mutation) -> State? {
        switch mutation {
        case .startSpinning:
            return previousState.with {
                $0.isSpinning  = true
                $0.resultIndex = nil
            }
            
        case .updateDataError:
            return previousState.with {
                $0.isSpinning    = false
                $0.resultIndex   = nil
                $0.wheelRotation = 0
                $0.isAnimating   = false
            }
            
        case .updateWheelRotation(let newRotation, let isAnimating):
            return previousState.with {
                $0.wheelRotation = newRotation
                $0.isAnimating   = isAnimating
            }
            
        case .stopSpinning(let resultIndex):
            return previousState.with {
                $0.isSpinning  = false
                $0.resultIndex = resultIndex
            }
            
        case .updateCountSpin(let count):
            return previousState.with {
                $0.countSpin = count
            }
            
        case .updateListGift(let listGift):
            return previousState.with {
                $0.listGift = listGift
            }
            
        case .updateListGiftAndCountSpint(let listGift, let count):
            return previousState.with {
                $0.listGift  = listGift
                $0.countSpin = count
            }
        }
    }
}


// MARK: - Helper
private
extension GNYearEndWheelInternalVM {
    func calculateTargetAngle(for index: Int) -> Double {
        let randomOffset    = Double.random(in: 10 ..< 30)
        // Góc cơ bản cho phần tử dựa trên index
        let baseAngle       = Constant.SECTION_ANGLE * Double(index)
        // Góc hiện tại (giới hạn trong phạm vi 0-360)
        let currentRotation = state.wheelRotation.truncatingRemainder(dividingBy : 360.0)
        // Góc mục tiêu
        return currentRotation + Constant.ADDITIONAL_SPINS + baseAngle + randomOffset
    }
    
    func startSpinAnimation(to targetAngle: Double, completion: @escaping () -> Void) {
        // Góc hiện tại
        let currentAngle  = state.wheelRotation.truncatingRemainder(dividingBy : 360.0)
        // Tổng góc xoay cần thiết
        let totalRotation = targetAngle - currentAngle
        let stepCount     = 200 // Số bước xoay (tăng số bước để mượt hơn)
        let stepAngle     = totalRotation / Double(stepCount) // Góc mỗi bước
        
        var currentStep = 0
        Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()
            .prefix(stepCount)
            .sink(receiveCompletion: { [weak self] _ in
                guard let self = self else { return }
                // Cập nhật trạng thái kết thúc
                self.mutation.send(.updateWheelRotation(
                    rotation: self.correctTargetAngle(for: targetAngle),
                    isAnimating: false
                ))
                completion()
            }, receiveValue: { [weak self] _ in
                guard let self = self else { return }
                let progress       = Double(currentStep) / Double(stepCount)
                // Tính easing (giảm dần tốc độ)
                let easedStepAngle = stepAngle * self.easeOutFactor(for : progress)
                // Góc mới
                let newAngle       = currentAngle + easedStepAngle * Double(currentStep)
                self.mutation.send(.updateWheelRotation(rotation: newAngle, isAnimating: true))
                
                currentStep += 1
            })
            .store(in: &cancellables)
    }
    
    /// Hàm easing (giảm dần tốc độ): Cubic Out
    func easeOutFactor(for progress: Double) -> Double {
        return 1 - pow(1 - progress, 3)
    }
    
    /// Đưa góc về phạm vi [0, 360)
    func normalizeAngle(_ angle: Double) -> Double {
        return angle.truncatingRemainder(dividingBy: 360.0)
    }
    
    /// Chuẩn hóa góc đích
    func correctTargetAngle(for targetAngle: Double) -> Double {
        let normalizedAngle = normalizeAngle(targetAngle)
        return normalizedAngle < 0 ? normalizedAngle + 360.0 : normalizedAngle
    }
}

// MARK: - Associated Types
extension GNYearEndWheelInternalVM {
    struct State: Then {
        var wheelRotation : Double             = 0
        var isAnimating   : Bool               = false
        var isSpinning    : Bool               = false
        var resultIndex   : Int?               = nil
        var countSpin     : Int?               = nil
        var listGift      : [GNLuckyGiftModel] = []
    }
    
    enum Action: Then {
        case getData
        case spinWheel
        case resetWheelRotation
    }
    
    enum Mutation: Then {
        case startSpinning
        /// Update lại data khi call api lỗi
        case updateDataError
        case updateWheelRotation(rotation: Double, isAnimating: Bool)
        case stopSpinning(resultIndex: Int)
        case updateCountSpin(count: Int)
        case updateListGift(listGift: [GNLuckyGiftModel])
        case updateListGiftAndCountSpint(listGift: [GNLuckyGiftModel], count: Int)
    }
    
    enum Navigation: Then {
        case showError(error: Error)
        case showDetailLuckyGift(gift: GNLuckyGiftModel)
    }
}

// MARK: - API
private
extension GNYearEndWheelInternalVM {
    /// Lấy danh sách quà
    func getListLuckyGift() {
        firstly {
            GNActivitiesService.pk_getListLuckyGift()
        }
        .done { [weak self] listGift in
            guard let self = self else { return }
            self.mutation.send(.updateListGift(listGift: listGift))
        }
        .catch { [weak self] error in
            guard let self = self else { return }
            
            self.mutation.send(.updateDataError)
            self.navigation.send(.showError(error: error))
        }
    }
    
    /// Lấy số lượt quay
    func getCountSpin() {
        firstly {
            GNActivitiesService.pk_getActivitiesVoteCount()
        }
        .done { [weak self] count in
            guard let self = self else { return }
            self.mutation.send(.updateCountSpin(count: count))
        }
        .catch { [weak self] error in
            guard let self = self else { return }
            
            self.mutation.send(.updateDataError)
            self.navigation.send(.showError(error: error))
        }
    }
}
