import SwiftUI

/// Raised, smaller text: the default style for `<sup>`.
///
/// The offset is taken from the surrounding size before the text shrinks, so
/// it lines up with the top of the text around it (see ``BaselineOffset``).
public struct SuperscriptStyle: TextStyle {
  public init() {}

  public func _collectAttributes(in attributes: inout AttributeContainer) {
    BaselineOffset(.em(0.35))._collectAttributes(in: &attributes)
    FontSize(.em(0.75))._collectAttributes(in: &attributes)
  }
}

/// Lowered, smaller text: the default style for `<sub>`.
public struct SubscriptStyle: TextStyle {
  public init() {}

  public func _collectAttributes(in attributes: inout AttributeContainer) {
    BaselineOffset(.em(-0.2))._collectAttributes(in: &attributes)
    FontSize(.em(0.75))._collectAttributes(in: &attributes)
  }
}
