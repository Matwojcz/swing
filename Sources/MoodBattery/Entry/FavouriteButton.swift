import SwiftUI

/// The star that marks a day as a favourite, beside "Log entry" and in the entry panel. One click marks it, another
/// unmarks it.
struct FavouriteButton: View {
    @Binding var isFavourite: Bool

    var body: some View {
        Button {
            isFavourite.toggle()
        } label: {
            FavouriteStar(isFilled: isFavourite)
        }
        .modifier(GlassButtonModifier())
        .help(isFavourite ? "Remove from favourites" : "Mark as a favourite day")
        .accessibilityLabel(isFavourite ? "Remove from favourites" : "Mark as a favourite day")
    }
}

/// The favourite star, filled in the favourite colour or as a plain outline.
struct FavouriteStar: View {
    var isFilled = true

    /// The colour of a favourite, wherever it shows.
    static let color = Color.yellow

    var body: some View {
        Image(systemName: isFilled ? "star.fill" : "star")
            .foregroundStyle(isFilled ? Self.color : Color.secondary)
    }
}
