import UIKit

enum InteriorType: CaseIterable {
    // Order = Figma A/04 W2 (1054:3296). Saved projects store the case name, so existing names never change.
    case livingroom, bedroom, kitchen, bathroom, dinningroom, office, kids, nursery, studio, hallway, walkInCloset,
         balcony, terrace, study, gaming, homeGym, homeTheater, laundry, toilet, attic, basement, garage, cafe, store

    /// Clay icon (Assets.xcassets/Rooms).
    var icon: UIImage {
        UIImage(named: "room_clay_\(assetKey)") ?? UIImage()
    }

    private var assetKey: String {
        switch self {
        case .livingroom: "living"
        case .bedroom: "bedroom"
        case .kitchen: "kitchen"
        case .bathroom: "bathroom"
        case .dinningroom: "dining"
        case .office: "office"
        case .kids: "kids"
        case .nursery: "nursery"
        case .studio: "studio"
        case .hallway: "hallway"
        case .walkInCloset: "closet"
        case .balcony: "balcony"
        case .terrace: "terrace"
        case .study: "study"
        case .gaming: "gaming"
        case .homeGym: "gym"
        case .homeTheater: "theater"
        case .laundry: "laundry"
        case .toilet: "toilet"
        case .attic: "attic"
        case .basement: "basement"
        case .garage: "garage"
        case .cafe: "cafe"
        case .store: "store"
        }
    }

    var name: String {
        switch self {
        case .livingroom: "Living room".localized
        case .bedroom: "Bedroom".localized
        case .kitchen: "Kitchen".localized
        case .bathroom: "Bathroom".localized
        case .dinningroom: "Dining room".localized
        case .office: "Home office".localized
        case .kids: "Kids room".localized
        case .nursery: "Nursery".localized
        case .studio: "Studio".localized
        case .hallway: "Hallway".localized
        case .walkInCloset: "Walk-in closet".localized
        case .balcony: "Balcony".localized
        case .terrace: "Terrace".localized
        case .study: "Study".localized
        case .gaming: "Gaming room".localized
        case .homeGym: "Home gym".localized
        case .homeTheater: "Home theater".localized
        case .laundry: "Laundry".localized
        case .toilet: "Toilet".localized
        case .attic: "Attic".localized
        case .basement: "Basement".localized
        case .garage: "Garage".localized
        case .cafe: "Café".localized
        case .store: "Store".localized
        }
    }

    /// English room name used inside the generation prompt.
    var promptDescriptor: String {
        switch self {
        case .livingroom: "living room"
        case .bedroom: "bedroom"
        case .kitchen: "kitchen"
        case .bathroom: "bathroom"
        case .dinningroom: "dining room"
        case .office: "home office"
        case .kids: "children's room"
        case .nursery: "baby nursery"
        case .studio: "studio apartment"
        case .hallway: "hallway"
        case .walkInCloset: "walk-in closet"
        case .balcony: "balcony"
        case .terrace: "terrace"
        case .study: "study room"
        case .gaming: "gaming room"
        case .homeGym: "home gym"
        case .homeTheater: "home theater room"
        case .laundry: "laundry room"
        case .toilet: "toilet room"
        case .attic: "attic"
        case .basement: "basement"
        case .garage: "garage"
        case .cafe: "café interior"
        case .store: "retail store interior"
        }
    }
}

enum ExteriorType: CaseIterable {
    case flat, house, cottage, mansion, townhouse, duplex, villa, cabin, farmhouse, bungalow, chalet, office
    
    var name: String {
        switch self {
            case .flat: "Flat".localized
            case .house: "House".localized
            case .cottage: "Cottage".localized
            case .mansion: "Mansion".localized
            case .townhouse: "Townhouse".localized
            case .duplex: "Duplex".localized
            case .villa: "Villa".localized
            case .cabin: "Cabin".localized
            case .farmhouse: "Farmhouse".localized
            case .bungalow: "Bungalow".localized
            case .chalet: "Chalet".localized
            case .office: "Office".localized
        }
    }

    var promptDescriptor: String {
        switch self {
        case .flat: "apartment building"
        case .house: "detached house"
        case .cottage: "cottage"
        case .mansion: "mansion"
        case .townhouse: "townhouse"
        case .duplex: "duplex"
        case .villa: "villa"
        case .cabin: "cabin"
        case .farmhouse: "farmhouse"
        case .bungalow: "bungalow"
        case .chalet: "chalet"
        case .office: "office building"
        }
    }
    
    var icon: String {
        switch self {
            case .flat: "flat_exterior_type_image.png"
            case .house: "house_exterior_type_image.png"
            case .cottage: "cottage_exterior_type_image.png"
            case .mansion: "mansion_exterior_type_image.png"
            case .townhouse: "townhouse_exterior_type_image.png"
            case .duplex: "duplex_exterior_type_image.png"
            case .villa: "villa_exterior_type_image.png"
            case .cabin: "cabin_exterior_type_image.png"
            case .farmhouse: "farmhouse_exterior_type_image.png"
            case .bungalow: "bungalow_exterior_type_image.png"
            case .chalet: "chalet_exterior_type_image.png"
            case .office: "office_exterior_type_image.png"
        }
    }
}

enum GardenType: CaseIterable {
    case noStyle, custom, frontGarden, cozy, minimalist, christmas, tropical, luxary, japaneese, english, mediterranean, bohemian, retro, rockery, modern, cottage

    var name: String {
        switch self {
        case .noStyle: "No Style".localized
        case .custom: "Custom".localized
        case .frontGarden: "Front Garden".localized
        case .cozy: "Cozy".localized
        case .minimalist: "Minimalist".localized
        case .christmas: "Сhristmas".localized
        case .tropical: "Tropical".localized
        case .luxary: "Luxary".localized
        case .japaneese: "Japanese Zen".localized
        case .english: "English".localized
        case .mediterranean: "Mediterranean".localized
        case .bohemian: "Bohemian".localized
        case .retro: "Retro".localized
        case .rockery: "Rockery".localized
        case .modern: "Modern".localized
        case .cottage: "Cottage garden style".localized
        }
    }

    var promptDescriptor: String {
        switch self {
        case .noStyle, .custom: ""
        case .frontGarden: "welcoming front garden"
        case .cozy: "cozy garden"
        case .minimalist: "minimalist garden"
        case .christmas: "Christmas garden"
        case .tropical: "tropical garden"
        case .luxary: "luxury garden"
        case .japaneese: "Japanese Zen garden"
        case .english: "English garden"
        case .mediterranean: "Mediterranean garden"
        case .bohemian: "bohemian garden"
        case .retro: "retro garden"
        case .rockery: "rock garden"
        case .modern: "modern landscaped garden (clean geometric paving, raised planters, ornamental grasses, outdoor lounge)"
        case .cottage: "English cottage garden (flower borders, rose arch, gravel paths, lush informal planting)"
        }
    }
    
    var icon: String {
        switch self {
        case .noStyle: "no_style_image.png"
        case .custom: "custom_style_image.png"
        case .frontGarden: "front_garden_garden_style_image"
        case .cozy: "cozy_garden_garden_style_image"
        case .minimalist: "minimalist_garden_style_image"
        case .christmas: "christmas_garden_style_image"
        case .tropical: "tropical_garden_style_image"
        case .luxary: "luxary_garden_style_image"
        case .japaneese: "japaneese_garden_style_image"
        case .english: "english_garden_style_image"
        case .mediterranean: "mediterranean_garden_style_image"
        case .bohemian: "bohemian_garden_style_image"
        case .retro: "retro_garden_style_image"
        case .rockery: "rockery_garden_style_image"
        case .modern: "xmas_garden_modern.jpg"
        case .cottage: "xmas_garden_cottage.jpg"
        }
    }

    /// Garden tile art (Figma A/07 T2, Assets.xcassets/Styles) where it exists, otherwise the catalog image.
    var toolImage: String {
        let figma: String?
        switch self {
        case .japaneese: figma = "japanese_zen"
        case .tropical: figma = "tropical"
        default: figma = nil
        }
        if let figma, UIImage(named: "xmas_garden_\(figma)") != nil { return "xmas_garden_\(figma).jpg" }
        return icon
    }
}
