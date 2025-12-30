//
//  GNYearEndGiftDetailView.swift
//  GNews
//
//  Created by Lương Minh Tuấn on 27/11/24.
//

import SwiftUI


extension GNYearEndGiftDetailView {
    struct Constant {
        static let IMAGE_WIDTH_HEIGHT = UIScreen.main.bounds.width * 0.8
    }
}

struct GNYearEndGiftDetailView: View {
    let uiimage: UIImage
    var onDisappearCallback: (() -> Void)?
    
    @Environment(\.presentationMode) var presentationMode
    @State private var isVisible         : Bool   = false
    @State private var backgroundOpacity : Double = 0.6
    @State private var isDismissing      : Bool   = false
    
    
    var body: some View {
        ZStack {
            // Nền đen mờ với độ mờ có thể thay đổi
            Color.black
                .opacity(backgroundOpacity) // Điều chỉnh độ mờ của nền
                .edgesIgnoringSafeArea(.all) // Nền phủ toàn màn hình
                .onTapGesture {
                    // Chặn ấn dismiss nhiều lần đang bị dính vào dismiss view cha
                    guard !isDismissing else { return }
                    isDismissing = true
                    
                    withAnimation {
                        isVisible         = false // Ẩn ảnh với hiệu ứng scale
                        backgroundOpacity = 0     // Nền nhạt dần
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        // Đợi hiệu ứng hoàn tất trước khi đóng view
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            
            // Ảnh hiển thị với hiệu ứng scale
            Image(uiImage: uiimage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: Constant.IMAGE_WIDTH_HEIGHT, height: Constant.IMAGE_WIDTH_HEIGHT)
                .scaleEffect(isVisible ? 1 : 0.5)
                .animation(.spring(), value: isVisible)
        }
        .onAppear {
            withAnimation {
                isVisible         = true // Khi view xuất hiện, ảnh phóng to dần
                backgroundOpacity = 0.6  // Nền đen dần hiện lên
            }
        }
        .onDisappear {
            isVisible = false
            onDisappearCallback?()
        }
    }
}

