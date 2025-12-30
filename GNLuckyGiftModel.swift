//
//  GNLuckyGiftModel.swift
//  GNews
//
//  Created by Lương Minh Tuấn on 26/11/24.
//

import Foundation
import ObjectMapper
import Then
import GComponents


struct GNLuckyGiftModel: Then {
    init() {}
    
    var id          = ""
    var object      = ""
    var type : Code = .LUCKY_WISH_CODE_2024
    var author      = ANewsAuthorModel()
    var content     = ""
    var created     = ""
}


extension GNLuckyGiftModel {
    var contentGift: Gift? {
        return Gift(JSONString: self.content)
    }
}

extension GNLuckyGiftModel {
    struct Gift {
        var gift    = ""
        var link    = ""
    }
    
    enum Code: String {
        case LUCKY_GIFT_CODE_2024 // Quà
        case LUCKY_WISH_CODE_2024 // May mắn
        case ADD_SPIN_CODE_2024   // Thêm lượt
        
        var index: Int {
            switch self {
            case .LUCKY_GIFT_CODE_2024:
                return [2, 6, 9].randomElement() ?? 2
            case .LUCKY_WISH_CODE_2024:
                return [0, 3, 5, 8].randomElement() ?? 0
            case .ADD_SPIN_CODE_2024:
                return [1, 4, 7].randomElement() ?? 1
            }
        }
    }
}

extension GNLuckyGiftModel: Mappable {
    public init?(map: Map) {}
    mutating func mapping(map : Map) {
        id      <- (map["id"], GKMapFromJSONToString)
        object  <- (map["object"], GKMapFromJSONToString)
        type    <- map["type"]
        author  <- map["author"]
        content <- map["content"]
        created <- map["created"]
    }
}

extension GNLuckyGiftModel.Gift: Mappable {
    public init?(map: Map) {}
    mutating func mapping(map : Map) {
        gift    <- map["gift"]
        link    <- map["link"]
    }
}
