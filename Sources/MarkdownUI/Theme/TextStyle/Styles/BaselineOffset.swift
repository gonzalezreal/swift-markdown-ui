import SwiftUI

/// A text style that raises (or, with a negative value, lowers) text from the
/// baseline, relative to the current font size.
///
/// The offset is resolved against the font size in effect when the style is
/// applied, so put it *before* any ``FontSize`` that shrinks the text — that is
/// how superscript sits at the height of the surrounding text, not its own.
/// Offsets accumulate, so a superscript inside a superscript rises again.
public struct BaselineOffset: TextStyle {
  private let offset: RelativeSize

  /// Creates a baseline offset text style.
  /// - Parameter offset: The offset, relative to the current font size.
  public init(_ offset: RelativeSize) {
    self.offset = offset
  }

  public func _collectAttributes(in attributes: inout AttributeContainer) {
    let fontSize = attributes.fontProperties?.scaledSize ?? FontProperties.defaultSize
    let points: CGFloat
    switch self.offset.unit {
    case .em:
      points = self.offset.value * fontSize
    case .rem:
      points = self.offset.value * (attributes.fontProperties?.size ?? FontProperties.defaultSize)
    }
    attributes.baselineOffset = (attributes.baselineOffset ?? 0) + points
  }
}
