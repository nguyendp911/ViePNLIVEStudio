import Foundation

struct BundledVocal: Identifiable {
    let id:String
    let title:String
    let artist:String
    let license:String
    let source:String
    let solo:Bool
    let licenseURL:String
    var file:URL? { Bundle.main.url(forResource:"vocal-"+id,withExtension:"m4a") }
    static let all:[BundledVocal] = [
        .init(id:"mary",title:"Mary Had a Little Lamb",artist:"Celestianpower",license:"Public domain (bản thu)",source:"https://commons.wikimedia.org/wiki/File:Mary_Had_a_Little_Lamb.ogg",solo:true,licenseURL:""),
        .init(id:"twinkle",title:"Twinkle, Twinkle, Little Star",artist:"Derrick Coetzee",license:"CC0 1.0",source:"https://commons.wikimedia.org/wiki/File:Twinkle_Twinkle_Little_Star_-_sung_with_full_lyrics.ogg",solo:true,licenseURL:"https://creativecommons.org/publicdomain/zero/1.0/"),
        .init(id:"birthday",title:"Happy Birthday (Gerard)",artist:"Celestianpower",license:"Public domain (bản thu)",source:"https://commons.wikimedia.org/wiki/File:Happy_Birthday_Gerard.ogg",solo:true,licenseURL:""),
        .init(id:"frere",title:"Frère Jacques",artist:"Flopinot2012",license:"CC BY-SA 3.0",source:"https://commons.wikimedia.org/wiki/File:Frere_Jacques_-_sujet.ogg",solo:true,licenseURL:"https://creativecommons.org/licenses/by-sa/3.0/"),
        .init(id:"shenandoah",title:"Shenandoah",artist:"USAF Band / Singing Sergeants; Floyd Werle & Michael Davis (arr.)",license:"Public domain tại Hoa Kỳ",source:"https://commons.wikimedia.org/wiki/File:Shenandoah_(2017)_-_Singing_Sergeants_-_United_States_Air_Force_Band.mp3",solo:false,licenseURL:"")
    ]
}
