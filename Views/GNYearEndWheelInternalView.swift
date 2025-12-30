//
//  GNYearEndWheelInternalView.swift
//  GNews
//
//  Created by Lương Minh Tuấn on 26/11/24.
//

import GComponents
import SwiftUI
import SDWebImage


extension GNYearEndWheelInternalView {
    struct Constant {
        static let BACKROUND_IMAGE    = "gn_ic_lucky_wheel_background"
        static let BACK_IMAGE         = "gn_ic_back_white"
        static let GHTK_TEXT_IMAGE    = "gn_ic_lucky_wheel_ghtk"
        static let MY_GIFT_IMAGE      = "gn_ic_lucky_wheel_my_gift"
        static let TEXT_LUCKY_IMAGE   = "gn_ic_lucky_wheel_text_lucky"
        static let LUCKY_WHEEL_ARROW  = "gn_ic_lucky_wheel_arrow"
        static let LUCKY_WHEEL_IMAGE  = "gn_ic_lucky_wheel"
        static let SPIN_IMAGE         = "gn_ic_lucky_wheel_spin"
        static let MOTOBIKE_IMAGE     = "gn_ic_lucky_wheel_motobike"
        static let ICON_HIU_HIU_IMAGE = "gn_ic_hiuhiu"
    }
}


struct GNYearEndWheelInternalView: View {
    @EnvironmentObject var hostingProvider: GKHostingControllerProvider
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject private var vm = GNYearEndWheelInternalVM()
    weak var fromVC : UIViewController?
    
    var body: some View {
        ZStack {
            // Background Image
            Image(Constant.BACKROUND_IMAGE, bundle: .GNews)
                .resizable()
                .scaledToFill()
                .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // Top Images
                HStack {
                    Image(Constant.BACK_IMAGE, bundle: .GNews)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .onTapGesture {
                            presentationMode.wrappedValue.dismiss()
                        }
                    
                    // GHTK
                    Image(Constant.GHTK_TEXT_IMAGE, bundle: .GNews)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 30)
                    
                    Spacer()
                    
                    // Quà của bạn
                    Image(Constant.MY_GIFT_IMAGE, bundle: .GNews)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 30)
                        .opacity(vm.state.listGift.first(keyPath: \.type, equal: .LUCKY_GIFT_CODE_2024) == nil ? 0 : 1)
                        .onTapGesture {
                            guard let gift = vm.state.listGift.first(keyPath: \.type, equal: .LUCKY_GIFT_CODE_2024),
                                  let imageGift = gift.contentGift?.link
                            else { return }
                            
                            openGiftDetail(imageURL: imageGift)
                        }
                }
                .padding(.top, (UIApplication.shared.windows.first?.safeAreaInsets.top ?? 0) > 20 ? 20 : 0) // Check if device has notch
                
                Spacer().frame(height: 5)
                
                // Title Image
                Image(Constant.TEXT_LUCKY_IMAGE, bundle: .GNews)
                    .resizable()
                    .scaledToFit()
                    .frame(minHeight: 70, maxHeight: 120)
                    .layoutPriority(1)
                
                Spacer().frame(minHeight: 5, maxHeight: 20)
                
                // Lucky Wheel with Arrow on Top
                ZStack {
                    // Wheel Image
                    Image(Constant.LUCKY_WHEEL_IMAGE, bundle: .GNews)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 340, height: 340) // Set max width as percentage of screen width
                        .rotationEffect(.degrees(vm.state.wheelRotation)) // Rotation based on state
                        .animation(vm.state.isAnimating ? .easeInOut(duration: 2) : nil,
                                   value: vm.state.wheelRotation)
                    // Arrow Image positioned at the top of the wheel
                    Image(Constant.LUCKY_WHEEL_ARROW, bundle: .GNews)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 35, height: 34)
                        .offset(x: 1) // Ảnh mũi tên có bóng nên cần để offset
                        .padding(.top, -(340/2) + 34)
                }
                
                Spacer().frame(minHeight: 5, maxHeight: 20)
                
                // Spin Button
                Image(Constant.SPIN_IMAGE, bundle: .GNews)
                    .resizable()
                    .scaledToFit()
                    .frame(minHeight: 20, maxHeight: 60)
                    .layoutPriority(1)
                    .onTapGesture {
                        vm.action.send(.spinWheel) // Trigger spin on tap
                    }
                
                if let countSpin = vm.state.countSpin {
                    Text("Bạn còn ")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white) +
                    Text("\(countSpin)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.yellow) +
                    Text(" lượt quay")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                } else {
                    Text("Đang lấy dữ liệu...")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                }
                
                Spacer().frame(minHeight: 5, maxHeight: 100).layoutPriority(0)
                
                // Motorbike Image
                Image(Constant.MOTOBIKE_IMAGE, bundle: .GNews)
                    .resizable()
                    .scaledToFit()
                    .frame(minHeight: 100, maxHeight: 200)
                    .layoutPriority(1)
                
                Spacer().frame(minHeight: 5, maxHeight: 20)
                    .layoutPriority(1)
            }
            .padding()
        }
        .onAppear() {
            vm.action.send(.getData)
        }
        .onReceive(vm.navigation, perform: handleNavigation)
    }
}

// MARK: - Action
private
extension GNYearEndWheelInternalView {
    func handleNavigation(_ navigation: GNYearEndWheelInternalVM.Navigation) {
        switch navigation {
        case .showDetailLuckyGift(let gift):
            guard let link = gift.contentGift?.link
            else { return }
            
            openGiftDetail(imageURL: link, delay: 2)
            
        case .showError(let error):
            guard let viewController = hostingProvider.viewController else { return }
            
            switch error {
            case GNActivitiesService.GNActivitiesError.emptyRotate:
                GKAlertHelper.showGHTKAlert(
                    message          : error.localizedDescription,
                    textAlignment    : .center,
                    iconStyle        : .custom(image: UIImage.init(gnNamed: Constant.ICON_HIU_HIU_IMAGE)),
                    okTitle          : "Vote ngay!",
                    cancelTitle      : AlertConstant.titleAction.Close,
                    okCompletion     : { [weak fromVC] in
                        guard let fromVC = fromVC else { return }
                        
                        let voteEndYearVC = OptionsVoteEndYearViewController.newVC()
                        fromVC.pushVC(voteEndYearVC)
                        presentationMode.wrappedValue.dismiss()
                    },
                    cancelCompletion : {},
                    canDismissOnTap  : false,
                    from             : viewController
                )
                
            default:
                GKAlertHelper.showGHTKAlert(
                    message         : error.localizedDescription,
                    canDismissOnTap : false,
                    from            : viewController
                )
            }
        }
    }
    
    func openGiftDetail(imageURL: String, delay: TimeInterval = 0) {
        SDWebImageManager.shared.loadImage(
            with     : URL(string: imageURL),
            options  : .retryFailed,
            progress : nil
        ) { (image, _, error, _, _, _) in
            guard let image = image,
                  error == nil
            else { return }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard let viewController = hostingProvider.viewController else { return }
                
                let hostingController = GNYearEndGiftDetailView(
                    uiimage             : image,
                    onDisappearCallback : {
                        vm.action.send(.resetWheelRotation)
                    }
                ).gk_embeddedInHostingController()
                
                hostingController.modalPresentationStyle = .overFullScreen
                hostingController.view.backgroundColor   = .clear
                
                viewController.present(hostingController, animated: false)
            }
        }
    }
}

/*
#Preview {
    GNYearEndWheelInternalView()
}
*/
