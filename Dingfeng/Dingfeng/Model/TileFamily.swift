//
//  MahjongTileAsset.swift
//  Peak
//
//  Tile asset catalog built via factory pattern for the mahjong game.
//

import UIKit

// MARK: - TileFamily Enum

/// Categorizes tiles into distinct visual families (suits).
enum TileFamily: String, CaseIterable {
    case alpha = "mjTileR"
    case beta = "mjTileS"
    case gamma = "mjTileT"

    /// The asset name prefix used when loading images from the bundle.
    var assetPrefix: String { rawValue }

    /// Number of ranks available within this family.
    static let ranksPerFamily: Int = 9

    /// Human-readable family name.
    var familyLabel: String {
        switch self {
        case .alpha: return "Bamboo"
        case .beta: return "Circle"
        case .gamma: return "Character"
        }
    }
}

// MARK: - MahjongTileAsset

/// Represents a single tile's visual and numeric identity.
struct MahjongTileAsset {
    /// The rendered artwork for this tile (loaded from asset catalog).
    let artwork: UIImage?
    /// Numeric face rank of the tile (1-9).
    let faceRank: Int
    /// The family to which this tile belongs.
    let family: TileFamily

    // MARK: - Initialization

    /// Private designated initializer; use factory methods for construction.
    private init(family: TileFamily, index: Int) {
        let imageName = "\(family.assetPrefix)_\(index)"
        self.artwork = UIImage(named: imageName)
        self.faceRank = index + 1
        self.family = family
    }

    // MARK: - Factory Methods

    /// Constructs the complete catalog of all tile assets across every family.
    /// Uses array mapping to programmatically generate all 27 tiles.
    static func buildCatalog() -> [MahjongTileAsset] {
        TileFamily.allCases.flatMap { family in
            (0..<TileFamily.ranksPerFamily).map { idx in
                MahjongTileAsset(family: family, index: idx)
            }
        }
    }

    /// Filters the complete collection to return only tiles of the specified rank.
    static func collection(forRank rank: Int) -> [MahjongTileAsset] {
        completeTileCollection.filter { $0.faceRank == rank }
    }

    /// Filters the complete collection to return tiles belonging to a specific family.
    static func collection(forFamily family: TileFamily) -> [MahjongTileAsset] {
        completeTileCollection.filter { $0.family == family }
    }

    /// Retrieves a single tile asset by family and zero-based index.
    static func tile(family: TileFamily, index: Int) -> MahjongTileAsset? {
        guard index >= 0, index < TileFamily.ranksPerFamily else { return nil }
        let offset = (TileFamily.allCases.firstIndex(of: family) ?? 0) * TileFamily.ranksPerFamily
        return completeTileCollection[offset + index]
    }

    /// Whether this tile's artwork was loaded successfully.
    var isValid: Bool { artwork != nil }
}

// MARK: - Global Tile Catalog

/// The singleton catalog containing every tile asset in the game.
/// Constructed once via factory and cached for the application lifetime.
let completeTileCollection: [MahjongTileAsset] = MahjongTileAsset.buildCatalog()

// MARK: - Named Accessors (backward-compatible aliasing)

/// Individual tile accessors generated programmatically.
/// Alpha family (indices 0-8)
let tileSetAlpha0 = completeTileCollection[0]
let tileSetAlpha1 = completeTileCollection[1]
let tileSetAlpha2 = completeTileCollection[2]
let tileSetAlpha3 = completeTileCollection[3]
let tileSetAlpha4 = completeTileCollection[4]
let tileSetAlpha5 = completeTileCollection[5]
let tileSetAlpha6 = completeTileCollection[6]
let tileSetAlpha7 = completeTileCollection[7]
let tileSetAlpha8 = completeTileCollection[8]

/// Beta family (indices 0-8)
let tileSetBeta0 = completeTileCollection[9]
let tileSetBeta1 = completeTileCollection[10]
let tileSetBeta2 = completeTileCollection[11]
let tileSetBeta3 = completeTileCollection[12]
let tileSetBeta4 = completeTileCollection[13]
let tileSetBeta5 = completeTileCollection[14]
let tileSetBeta6 = completeTileCollection[15]
let tileSetBeta7 = completeTileCollection[16]
let tileSetBeta8 = completeTileCollection[17]

/// Gamma family (indices 0-8)
let tileSetGamma0 = completeTileCollection[18]
let tileSetGamma1 = completeTileCollection[19]
let tileSetGamma2 = completeTileCollection[20]
let tileSetGamma3 = completeTileCollection[21]
let tileSetGamma4 = completeTileCollection[22]
let tileSetGamma5 = completeTileCollection[23]
let tileSetGamma6 = completeTileCollection[24]
let tileSetGamma7 = completeTileCollection[25]
let tileSetGamma8 = completeTileCollection[26]
