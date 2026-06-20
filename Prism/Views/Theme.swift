import SwiftUI

enum Theme {
    static let accent = Color(red: 0.36, green: 0.42, blue: 0.95)
    static let grid = [GridItem(.adaptive(minimum: 104), spacing: 8)]
}

extension View {
    func cardCorner() -> some View { clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)) }
}
